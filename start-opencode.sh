#!/bin/zsh
set -euo pipefail

if ! command -v python3 >/dev/null 2>&1; then
  print -u2 "Python 3 est requis."
  exit 1
fi

CONFIG_FILE="${DEVX_CONFIG_FILE:-$HOME/.devx-opencode.conf}"
if [[ -f "$CONFIG_FILE" ]]; then
  source "$CONFIG_FILE"
else
  read "SITE_URL?URL du site : "
  read "LAUNCH_BUTTON?Texte du bouton de lancement : "
  read "ENVIRONMENT_TITLE?Titre de l'environnement à choisir : "
  read "START_BUTTON?Texte du bouton de démarrage : "
  read "REMOTE_FILE?Chemin du fichier distant contenant la clé : "
  read "REMOTE_VARIABLE?Nom de la variable distante : "
  read "LOCAL_VARIABLE?Nom de la variable locale à mettre à jour : "
  read "SERVER_COMMAND?Commande locale à lancer à la fin : "
  {
    print "SITE_URL=${(q)SITE_URL}"
    print "LAUNCH_BUTTON=${(q)LAUNCH_BUTTON}"
    print "ENVIRONMENT_TITLE=${(q)ENVIRONMENT_TITLE}"
    print "START_BUTTON=${(q)START_BUTTON}"
    print "REMOTE_FILE=${(q)REMOTE_FILE}"
    print "REMOTE_VARIABLE=${(q)REMOTE_VARIABLE}"
    print "LOCAL_VARIABLE=${(q)LOCAL_VARIABLE}"
    print "SERVER_COMMAND=${(q)SERVER_COMMAND}"
  } > "$CONFIG_FILE"
  chmod 600 "$CONFIG_FILE"
  print "Configuration enregistrée dans $CONFIG_FILE"
fi

python3 - "$SITE_URL" "$LAUNCH_BUTTON" "$ENVIRONMENT_TITLE" "$START_BUTTON" "$REMOTE_FILE" "$REMOTE_VARIABLE" "$LOCAL_VARIABLE" "$SERVER_COMMAND" <<'PY'
import sys, subprocess, getpass
from pathlib import Path

try:
    from playwright.sync_api import sync_playwright
except ImportError:
    print("Playwright est requis. Installation : python3 -m pip install playwright")
    raise SystemExit(1)

url, launch_button, environment_title, start_button, remote_file, remote_variable, local_variable, server_command = sys.argv[1:]

with sync_playwright() as p:
    # Chrome Chromium est utilisé ici ; le profil Playwright est séparé du Chrome personnel.
    # La première exécution permet donc de se connecter manuellement si nécessaire.
    context = p.chromium.launch_persistent_context(
        str(Path.home() / ".devx-playwright-profile"),
        channel="chrome",
        headless=False,
        args=["--start-maximized"],
        viewport=None,
    )
    page = context.pages[0] if context.pages else context.new_page()
    page.goto(url, wait_until="domcontentloaded")

    print("\nChrome est ouvert. Si une page SSO apparaît, termine la connexion dans Chrome.")
    input("Quand la page avec le bouton de lancement est visible, appuie sur Entrée… ")

    page.get_by_role("button", name=launch_button, exact=True).click()
    env = page.locator("h4", has_text=environment_title).locator(
        f"xpath=ancestor::div[.//button[normalize-space()='{start_button}']][1]"
    )
    env.get_by_role("button", name=start_button, exact=True).click()

    # Attend la fin du provisioning et l’arrivée de VS Code.
    page.wait_for_url("**", wait_until="domcontentloaded", timeout=300000)
    page.wait_for_timeout(8000)

    print("\nLe terminal de la VM devrait être prêt.")
    print("La commande de lecture va être préparée dans le terminal.")
    print("Si le terminal n'est pas déjà actif, clique dedans puis appuie sur Entrée.")
    input("Appuie sur Entrée pour continuer… ")

    # Ne récupère pas automatiquement la clé : cela évite qu'elle apparaisse dans les logs.
    print("Commande à exécuter dans le terminal de la VM :")
    print(f"grep '^{remote_variable}=' {remote_file}")
    print("Copie uniquement la valeur après le signe =, puis colle-la ici.")

context.close()

api_key = getpass.getpass("Valeur de API_KEY (saisie masquée) : ").strip()
if not api_key:
    raise SystemExit("Aucune clé fournie.")

zshrc = Path.home() / ".zshrc"
old = zshrc.read_text() if zshrc.exists() else ""
lines = old.splitlines()
replacement = f"export {local_variable}={api_key!r}"
found = False
new_lines = []
for line in lines:
    if line.lstrip().startswith(f"export {local_variable}=") or line.lstrip().startswith(f"{local_variable}="):
        if not found:
            new_lines.append(replacement)
            found = True
    else:
        new_lines.append(line)
if not found:
    if new_lines and new_lines[-1] != "":
        new_lines.append("")
    new_lines.append(replacement)
zshrc.write_text("\n".join(new_lines) + "\n")

print(f"{zshrc} mis à jour.")
subprocess.run(["zsh", "-lc", f"source ~/.zshrc && {server_command}"], check=False)
PY
