# Pubblicare www.enricod.it

Il sito è statico: si costruisce in locale con Hugo e si carica via FTP. Sul
server non gira niente a ogni richiesta.

## Dov'è il sito

Hosting condiviso **TopHost**, su infrastruttura Seeweb.

| | |
|---|---|
| Host FTP | `ftp.enricod.it` (= `www.enricod.it` = `217.64.195.236` = `w-06.th.seeweb.it`) |
| Protocollo | FTP **esplicito su TLS**, porta 21. In chiaro non è accettato |
| Utente | `enricod.it` |
| Docroot | `/htdocs` — è anche la cartella in cui atterra il login |
| SSH / SFTP | **non disponibili**, porta 22 chiusa |

Fuori da `/htdocs` ci sono altre due cartelle che **non vanno toccate**:
`/conf` (di proprietà di root, contiene `php.ini`) e `/cgi-bin`. Appartengono
all'hosting, non al sito.

Conseguenza importante: non c'è modo di installare Hugo sul server né di
modificare la configurazione di nginx. La build si fa **sempre in locale**, e i
redirect dai vecchi indirizzi vivono in `.htaccess`, non in `nginx.conf`.

## Preparazione, una volta sola

Credenziali in `~/.netrc`, leggibile solo da te:

```bash
cat >> ~/.netrc <<'EOF'
machine ftp.enricod.it
login enricod.it
password LA-TUA-PASSWORD
EOF
chmod 600 ~/.netrc
```

Serve Hugo **extended** (`hugo version` deve stampare `+extended`).

## Pubblicare

```bash
python3 deploy/ftp-deploy.py --dry-run   # mostra cosa farebbe, non tocca nulla
python3 deploy/ftp-deploy.py             # pubblica, chiedendo conferma
```

Lo script costruisce il sito, carica, sostituisce e verifica. Prima di
cancellare qualsiasi cosa chiede di scrivere `PUBBLICA`.

### Perché uno script e non FileZilla

Per un dettaglio che morde: **il sito nuovo e quello vecchio hanno entrambi una
cartella `css/` e una `fonts/`**. Caricando sopra e cancellando dopo si
cancellano anche i file appena caricati, e il sito resta senza foglio di stile.

Lo script evita il problema con l'ordine giusto:

1. carica tutto in `/htdocs/_new` — il sito vivo non è ancora toccato, e se il
   trasferimento si interrompe non è successo niente
2. cancella il contenuto precedente di `/htdocs`
3. sposta `_new/*` al suo posto con dei rename (istantanei, nessun trasferimento)
4. carica `.htaccess` per ultimo
5. verifica pagine e redirect via HTTPS

Se preferisci farlo a mano con FileZilla — crittografia **"Richiedi FTP
esplicito su TLS"** — segui gli stessi cinque passi in quell'ordine.

## I redirect dai vecchi indirizzi

Il sito è indicizzato dal 2016. `deploy/htaccess` mantiene vivi i vecchi
indirizzi e viene caricato come `.htaccess` nella docroot:

| Vecchio | Nuovo |
|---|---|
| `/index.php` | `/` |
| `/galleries.php` | `/galleries/` |
| `/gallery.php?g=<nome>` | `/galleries/<nome>/` |
| `/about.php` | `/about/` |

**Due trappole, entrambe incontrate davvero durante la prima pubblicazione.**

*`RewriteOptions Inherit` non è decorativo.* Attivare `RewriteEngine On` in un
`.htaccess` **scarta le regole rewrite ereditate** dalla configurazione
superiore — e fra quelle c'è il redirect http→https di TopHost. Senza quella
riga il sito resta raggiungibile in chiaro su `http://` senza redirigere. È
successo, per qualche minuto.

*Le destinazioni sono assolute e in `https://` di proposito.* Apache sta dietro
un terminatore TLS e non sa di essere su HTTPS: con una destinazione relativa
genera un `Location:` in `http://`, e il visitatore fa due redirect invece di uno.

Se un giorno gli override venissero disattivati, il sintomo è che `.htaccess`
viene ignorato (i `.php` danno 404 invece di 301). Per riprovarlo, carica un
file con la sola riga `RewriteRule ^prova$ /about/ [R=301,L]` e controlla che
`https://www.enricod.it/prova` risponda 301.

## Verificare dopo la pubblicazione

Lo script lo fa da solo, ma a mano:

```bash
for u in / /galleries/ /galleries/ethiopia/ /about/; do
  printf '%-26s %s\n' "$u" "$(curl -sI -m 15 -o /dev/null -w '%{http_code}' https://www.enricod.it$u)"
done

for u in /index.php /galleries.php /about.php "/gallery.php?g=ethiopia"; do
  printf '%-26s %s -> %s\n' "$u" \
    "$(curl -sI -m 15 -o /dev/null -w '%{http_code}' "https://www.enricod.it$u")" \
    "$(curl -sI -m 15 -o /dev/null -w '%{redirect_url}' "https://www.enricod.it$u")"
done

curl -sI -m 15 -o /dev/null -w 'http -> %{redirect_url}\n' http://www.enricod.it/
```

Le pagine devono dare `200`, i quattro vecchi indirizzi `301` verso le nuove in
`https`, e `http://` deve redirigere a `https://`.

## Tornare indietro

Non c'è un rollback automatico: la pubblicazione precedente viene cancellata dal
server. Le vie di ritorno sono due.

Il sito PHP originale è archiviato nel repository al commit `98f0091`, e ne
esiste una copia scaricata dal server in
`~/Projects/www.enricod.it-BACKUP-2026-09-16/` (837 file, verificati byte per
byte contro quel commit: coincidevano tutti tranne un `.DS_Store`).

Per ripubblicare una versione precedente del sito Hugo basta tornare al commit
che vuoi, ricostruire e ripubblicare:

```bash
git checkout <sha>
python3 deploy/ftp-deploy.py
git checkout main
```

## Cose da sapere

**TopHost banna l'IP dopo pochi login falliti.** È successo durante la prima
pubblicazione: la porta 21 ha smesso di rispondere per un po'. Se ti ritrovi con
dei timeout dopo aver sbagliato la password, non insistere — aspetta.

**Il certificato del server è appuntato** in `deploy/ftp-deploy.py`
(`CERT_SHA256`). Il certificato è autentico ma la catena che il server presenta
è incompleta, quindi la verifica standard non funziona; l'impronta la
sostituisce e viene controllata prima di inviare le credenziali. **Scade il
2027-02-12**: al rinnovo lo script si fermerà con "impronta inattesa", ed è il
comportamento voluto. Le istruzioni per aggiornarla sono nel commento sopra la
costante.

**La password FTP viaggia dentro il canale TLS**, ma l'account resta un accesso
FTP condiviso: cambiala se hai motivo di pensare che sia trapelata.

## Appendice: se un giorno il sito passa su un VPS

`deploy/nginx.conf` contiene la configurazione nginx equivalente — stessi
redirect, più il blocco sulla porta 80 e la canonicalizzazione su `www`. Non è
usata su TopHost e non può esserlo.

Lo scenario per cui era stata scritta — repository git bare sul server, hook
`post-receive` che ricostruisce con Hugo a ogni `git push` — resta valido su una
macchina con shell propria, ed è quello che servirebbe se un giorno arrivasse
l'interfaccia di amministrazione descritta nello spec, perché quella deve poter
ricostruire il sito da sé. Su questo hosting non è possibile: senza Hugo sul
server, ogni pubblicazione passa necessariamente da una build locale.
