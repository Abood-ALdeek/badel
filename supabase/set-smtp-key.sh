#!/bin/sh
# Saves the Brevo SMTP key for the code emails, then restarts the auth service.
# Lives on the server at ~/projects/badel-supabase/set-smtp-key.sh.
# Easiest (in PowerShell, right after copying the key in Brevo):
#   Get-Clipboard | ssh adham-srv2 sh ~/projects/badel-supabase/set-smtp-key.sh
set -e
cd "$(dirname "$0")"
if [ -t 0 ]; then
  printf "Paste the Brevo SMTP key (starts with xsmtpsib-; nothing shows while typing), then press Enter: "
  stty -echo; read KEY; stty echo; echo
else
  read KEY || true
fi
# Drop spaces or line breaks that sneak in when pasting.
KEY=$(printf %s "$KEY" | tr -d " \r\n\t")
case "$KEY" in
  xsmtpsib-*) ;;
  xkeysib-*) echo "That is a Brevo API key. Copy the SMTP key instead (SMTP & API -> SMTP tab)."; exit 1 ;;
  "") echo "Nothing was pasted. Copy the key in Brevo first, then try again."; exit 1 ;;
  *) echo "That is not a Brevo SMTP key (it must start with xsmtpsib-). Nothing was changed."; exit 1 ;;
esac
grep -v "^SMTP_PASS=" .env > .env.tmp
printf "SMTP_PASS=%s\n" "$KEY" >> .env.tmp
mv .env.tmp .env && chmod 600 .env
docker compose up -d auth >/dev/null 2>&1
echo "Saved. Code emails will now be sent through Brevo."
