have_file deploy/nginx.conf   "nginx config committed"
have_file deploy/post-receive "post-receive hook committed"
have_file docs/DEPLOY.md      "deploy runbook committed"

# every old URL is redirected
contains deploy/nginx.conf '/index.php'     "index.php redirected"
contains deploy/nginx.conf '/galleries.php' "galleries.php redirected"
contains deploy/nginx.conf '/about.php'     "about.php redirected"
contains deploy/nginx.conf 'arg_g'          "gallery.php query string handled"

# every gallery is in the redirect map
for g in ethiopia mongolia padania; do
  contains deploy/nginx.conf "$g" "$g is in the redirect map"
done

contains deploy/post-receive 'hugo' "hook builds the site"

# deployment robustness
contains deploy/post-receive 'cleanDestinationDir' "deploy removes orphaned output"
contains deploy/nginx.conf   '\.(css|js)$'         "only fingerprinted assets are cached immutable"
contains docs/DEPLOY.md      'scp -r deploy'       "runbook says how to get the files onto the VPS"
