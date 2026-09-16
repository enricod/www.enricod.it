# Il sito sta su hosting condiviso TopHost: i redirect attivi sono in
# deploy/htaccess e la pubblicazione avviene con deploy/ftp-deploy.py.
# deploy/nginx.conf è conservato per un'eventuale migrazione su VPS.

have_file deploy/htaccess       "regole .htaccess presenti"
have_file deploy/ftp-deploy.py  "script di pubblicazione presente"
have_file docs/DEPLOY.md        "runbook presente"

# --- i quattro vecchi indirizzi sono redirezionati ---
# Nel file i punti sono protetti (^index\.php$): cerco la forma reale,
# non quella leggibile, altrimenti l'asserzione passa per caso sui commenti.
contains deploy/htaccess 'index\.php'     "index.php redirezionato"
contains deploy/htaccess 'galleries\.php' "galleries.php redirezionato"
contains deploy/htaccess 'about\.php'     "about.php redirezionato"
contains deploy/htaccess 'gallery\.php'   "gallery.php redirezionato"
contains deploy/htaccess 'QUERY_STRING'   "gallery.php?g= gestito via RewriteCond"

for g in ethiopia mongolia padania; do
  contains deploy/htaccess "$g" "$g presente nella regola di redirect"
done

# Le destinazioni devono essere assolute in https: dietro il terminatore TLS
# una destinazione relativa produce un Location in http:// e un secondo salto.
contains deploy/htaccess 'https://www.enricod.it/galleries/' "destinazioni assolute in https"

# Senza questa riga, RewriteEngine On scarta le regole ereditate — fra cui il
# redirect http->https dell'hosting. È già successo in produzione.
contains deploy/htaccess 'RewriteOptions Inherit' "le regole rewrite ereditate restano attive"

# index.html deve prendere il posto del vecchio index.php
contains deploy/htaccess 'DirectoryIndex index.html' "index.html è la pagina predefinita"

# --- lo script di pubblicazione ---
# Il sito nuovo e quello vecchio hanno entrambi css/ e fonts/: senza staging
# la cancellazione del vecchio porterebbe via anche i file appena caricati.
contains deploy/ftp-deploy.py '_new'         "pubblicazione con cartella di staging"
contains deploy/ftp-deploy.py 'prot_p'       "il canale dati è cifrato, non solo il login"
contains deploy/ftp-deploy.py 'CERT_SHA256'  "il certificato del server è appuntato"
contains deploy/ftp-deploy.py 'netrc'        "le credenziali stanno fuori, in ~/.netrc"
if grep -qE 'password[[:space:]]*=[[:space:]]*["'"'"']' deploy/ftp-deploy.py; then
  no "nessuna credenziale scritta nello script"
else
  ok "nessuna credenziale scritta nello script"
fi

# --- il runbook descrive la procedura reale ---
contains docs/DEPLOY.md 'ftp-deploy.py'          "il runbook indica come pubblicare"
contains docs/DEPLOY.md 'RewriteOptions Inherit' "il runbook avverte della trappola rewrite"
contains docs/DEPLOY.md '/conf'                  "il runbook dice cosa non toccare"
lacks    docs/DEPLOY.md 'git push vps'           "nessun residuo della procedura VPS"

# --- la configurazione nginx conservata resta coerente ---
contains deploy/nginx.conf 'NON IN USO' "nginx.conf è marcato come non in uso"
contains deploy/nginx.conf 'arg_g'      "nginx.conf gestisce ancora la query string"
