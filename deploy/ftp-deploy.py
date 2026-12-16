#!/usr/bin/env python3
"""Pubblica public/ su TopHost via FTP esplicito su TLS.

    python3 deploy/ftp-deploy.py --dry-run    # mostra cosa farebbe
    python3 deploy/ftp-deploy.py              # pubblica davvero

Le credenziali NON stanno qui. Vanno in ~/.netrc (chmod 600):

    machine ftp.enricod.it
    login enricod.it
    password LA-TUA-PASSWORD

Perché uno script invece di FileZilla a mano: il sito nuovo e quello vecchio
hanno entrambi una cartella css/ e una fonts/. Caricando sopra e cancellando
dopo si cancellano anche i file nuovi. Questo script carica prima in una
cartella di staging, poi cancella, poi sposta — nell'ordine che evita il
problema. Vedi docs/DEPLOY.md.
"""
import argparse, ftplib, hashlib, io, netrc, os, ssl, subprocess, sys, time

HOST = "ftp.enricod.it"

# Impronta SHA-256 del certificato del server, rilevata il 2026-09-16.
#
# Perché appuntarla invece di usare la verifica normale: il certificato è
# autentico (DigiCert/RapidSSL per *.th.seeweb.it, la macchina reale è
# w-06.th.seeweb.it), ma è inutilizzabile con la verifica standard per due
# motivi. Il nome non copre ftp.enricod.it, e soprattutto il server NON invia
# il certificato intermedio, quindi la catena non si chiude contro nessuno
# trust store. Disattivare e basta i controlli lascerebbe passare un MITM:
# il canale sarebbe cifrato ma non autenticato, e le credenziali FTP
# viaggiano dentro.
#
# Appuntare l'impronta risolve: accettiamo ESATTAMENTE questo certificato e
# nient'altro, e il confronto avviene PRIMA di spedire le credenziali.
#
# Il certificato scade il 2027-02-12. Quando TopHost lo rinnova questo script
# smette di funzionare con "impronta inattesa": è il comportamento voluto.
# Per aggiornarlo, dopo esserti accertato che non ci sia nulla di strano:
#
#   openssl s_client -connect ftp.enricod.it:21 -starttls ftp </dev/null 2>/dev/null \
#     | openssl x509 -noout -fingerprint -sha256 | sed 's/.*=//' | tr -d ':'
CERT_SHA256 = "FE7FBAED5ECBF4D4DFFBE1A6D3D71D1E40BEF84523A1553A6B2A1E50BF2E6FD1"
DOCROOT = "/htdocs"
STAGING = "/htdocs/_new"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCAL = os.path.join(ROOT, "public")
HTACCESS = os.path.join(ROOT, "deploy", "htaccess")

# Lasciate in pace: sono dell'hosting, non del sito. /conf appartiene a root
# e contiene php.ini; /cgi-bin fa parte della struttura dell'account.
KEEP_OUTSIDE_DOCROOT = ("/conf", "/cgi-bin")


def connect():
    # Di norma ~/.netrc; NETRC_FILE permette di indicarne un altro.
    try:
        creds = netrc.netrc(os.environ.get("NETRC_FILE") or None).authenticators(HOST)
    except FileNotFoundError as e:
        sys.exit(
            f"file netrc non trovato ({e.filename}).\n"
            "Crealo con le credenziali FTP e chmod 600:\n\n"
            f"    machine {HOST}\n"
            "    login enricod.it\n"
            "    password LA-TUA-PASSWORD\n"
        )
    if not creds:
        sys.exit(f"nessuna credenziale per {HOST} nel file netrc")
    login, _, password = creds

    # La verifica standard non è utilizzabile qui (vedi CERT_SHA256): al suo
    # posto confrontiamo l'impronta del certificato, prima di autenticarci.
    ctx = ssl.create_default_context()
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE

    f = ftplib.FTP_TLS(context=ctx, timeout=60)
    f.connect(HOST, 21)
    f.auth()                                  # STARTTLS, ancora senza credenziali

    der = f.sock.getpeercert(binary_form=True)
    got = hashlib.sha256(der).hexdigest().upper()
    if got != CERT_SHA256.upper():
        f.close()
        sys.exit(
            "certificato inatteso da " + HOST + " — NON invio le credenziali.\n"
            "  atteso: " + CERT_SHA256 + "\n"
            "  visto:  " + got + "\n"
            "Se TopHost ha appena rinnovato il certificato, aggiorna CERT_SHA256\n"
            "in questo file. Altrimenti fermati: qualcuno sta intercettando."
        )

    f.login(login, password)
    f.prot_p()          # cifra anche il canale dati, non solo il login
    f.set_pasv(True)
    return f


def walk(f, path, depth=0):
    """(kind, path, size) per tutto ciò che sta sotto path, ricorsivamente."""
    if depth > 12:
        return
    lines = []
    f.retrlines("LIST " + path, lines.append)
    for l in lines:
        parts = l.split(None, 8)
        if len(parts) < 9:
            continue
        name = parts[8]
        if name in (".", ".."):
            continue
        full = path.rstrip("/") + "/" + name
        if l[0] == "d":
            yield ("dir", full, 0)
            yield from walk(f, full, depth + 1)
        else:
            yield ("file", full, int(parts[4]))


def build():
    print("== build")
    r = subprocess.run(["hugo", "--gc", "--minify", "--panicOnWarning"],
                       cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("build fallita:\n" + r.stdout + r.stderr)
    n = sum(len(fs) for _, _, fs in os.walk(LOCAL))
    print(f"   {n} file in public/")
    return n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--skip-build", action="store_true")
    args = ap.parse_args()

    if not args.skip_build:
        build()
    if not os.path.isdir(LOCAL):
        sys.exit("public/ non esiste: esegui prima `hugo --gc --minify`")

    local_files = [os.path.join(r, n) for r, _, fs in os.walk(LOCAL) for n in fs]
    mb = sum(os.path.getsize(p) for p in local_files) / 1024 / 1024

    f = connect()
    esistenti = [p for _, p, _ in walk(f, DOCROOT) if p.count("/") == 2]
    print(f"\n== in {DOCROOT} ci sono {len(esistenti)} elementi di primo livello")
    print(f"== da pubblicare: {len(local_files)} file, {mb:.1f} MB")

    if args.dry_run:
        print("\n--dry-run: niente è stato modificato.")
        print("Verrebbero cancellati:", ", ".join(sorted(os.path.basename(p) for p in esistenti)) or "(niente)")
        f.quit()
        return

    print(f"\nATTENZIONE: sto per cancellare il contenuto di {DOCROOT} sul sito vivo.")
    print(f"Intoccati: {', '.join(KEEP_OUTSIDE_DOCROOT)}")
    if input("scrivi PUBBLICA per procedere: ").strip() != "PUBBLICA":
        f.quit()
        sys.exit("annullato.")

    # 1. staging — il sito vivo non è ancora toccato
    print(f"\n== 1/4 caricamento in {STAGING}")
    try:
        for kind, p, _ in reversed(list(walk(f, STAGING))):
            (f.delete if kind == "file" else f.rmd)(p)
        f.rmd(STAGING)
    except (ftplib.error_perm, ftplib.error_temp):
        # Lo staging di norma non esiste. A seconda del server, LIST su una
        # cartella inesistente risponde 550 (error_perm) o 450 (error_temp,
        # è il caso di TopHost): in entrambi i casi non c'è nulla da pulire.
        pass
    f.mkd(STAGING)
    made, done = set(), 0
    for local in sorted(local_files):
        rel = os.path.relpath(local, LOCAL).replace(os.sep, "/")
        remote = f"{STAGING}/{rel}"
        d = os.path.dirname(remote)
        if d not in made:
            parts = d.split("/")
            for i in range(3, len(parts) + 1):
                sub = "/".join(parts[:i])
                if sub and sub not in made:
                    try:
                        f.mkd(sub)
                    except ftplib.error_perm:
                        pass
                    made.add(sub)
        with open(local, "rb") as fh:
            f.storbinary("STOR " + remote, fh, blocksize=65536)
        done += 1
        if done % 100 == 0:
            print(f"   {done}/{len(local_files)}")
    print(f"   {done} file caricati")

    # 2. via il vecchio
    print("\n== 2/4 cancellazione del sito precedente")
    nf = nd = 0
    for kind, p, _ in reversed(list(walk(f, DOCROOT))):
        if p == STAGING or p.startswith(STAGING + "/"):
            continue
        try:
            if kind == "file":
                f.delete(p); nf += 1
            else:
                f.rmd(p); nd += 1
        except ftplib.error_perm as e:
            print(f"   ! {p}: {e}")
    print(f"   {nf} file, {nd} cartelle")

    # 3. lo staging diventa il sito
    print("\n== 3/4 spostamento")
    entries = []
    f.retrlines("NLST " + STAGING, entries.append)
    for name in sorted(e.rsplit("/", 1)[-1] for e in entries):
        if name in (".", ".."):
            continue
        f.rename(f"{STAGING}/{name}", f"{DOCROOT}/{name}")
    try:
        f.rmd(STAGING)
    except ftplib.error_perm:
        pass
    print(f"   {len(entries)} elementi spostati")

    # 4. .htaccess per ultimo: contiene i 301 e DirectoryIndex
    print("\n== 4/4 .htaccess")
    with open(HTACCESS, "rb") as fh:
        f.storbinary("STOR " + DOCROOT + "/.htaccess", io.BytesIO(fh.read()))
    f.quit()
    print("   caricato")

    # verifica
    print("\n== verifica")
    time.sleep(4)
    checks = [("https://www.enricod.it/", "200"),
              ("https://www.enricod.it/galleries/", "200"),
              ("http://www.enricod.it/", "301"),
              ("https://www.enricod.it/index.php", "301"),
              ("https://www.enricod.it/gallery.php?g=ethiopia", "301")]
    bad = 0
    for url, atteso in checks:
        got = subprocess.run(["curl", "-sI", "-m", "15", "-o", "/dev/null",
                              "-w", "%{http_code}", url],
                             capture_output=True, text=True).stdout.strip()
        ok = got == atteso
        bad += not ok
        print(f"   {'ok ' if ok else 'NO '} {url}  {got} (atteso {atteso})")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
