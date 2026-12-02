#!/bin/zsh
set -euo pipefail

if ! command -v python3 >/dev/null 2>&1; then
  print -u2 "Python 3 est requis."
  exit 1
fi

SITE_URL="${1:-${DEVX_URL:-}}"
if [[ -z "$SITE_URL" ]]; then
  read "SITE_URL?URL du site DevX : "
fi

python3 - "$SITE_URL" <<'PY'
import sys, subprocess, getpass
from pathlib import Path

try:
    from playwright.sync_api import sync_playwright
except ImportError:
    print("Playwright est requis. Installation : python3 -m pip install playwright && python3 -m playwright install chromium")
    raise SystemExit(1)

url = sys.argv[1]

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

    page.get_by_role("button", name="Launch Server", exact=True).click()
    env = page.locator("h4", has_text="DevX for Go").locator(
        "xpath=ancestor::div[.//button[normalize-space()='Start']][1]"
    )
    env.get_by_role("button", name="Start", exact=True).click()

    # Attend la fin du provisioning et l’arrivée de VS Code.
    page.wait_for_url("**", wait_until="domcontentloaded", timeout=300000)
    page.wait_for_timeout(8000)

    print("\nLe terminal de la VM devrait être prêt.")
    print("La commande de lecture va être préparée dans le terminal.")
    print("Si le terminal n'est pas déjà actif, clique dedans puis appuie sur Entrée.")
    input("Appuie sur Entrée pour continuer… ")

    # Ne récupère pas automatiquement la clé : cela évite qu'elle apparaisse dans les logs.
    print("Commande à exécuter dans le terminal de la VM :")
    print("grep '^API_KEY=' /home/coder/.continue/.env")
    print("Copie uniquement la valeur après le signe =, puis colle-la ici.")

context.close()

api_key = getpass.getpass("Valeur de API_KEY (saisie masquée) : ").strip()
if not api_key:
    raise SystemExit("Aucune clé fournie.")

zshrc = Path.home() / ".zshrc"
old = zshrc.read_text() if zshrc.exists() else ""
lines = old.splitlines()
replacement = f"export AI4DEV_API_TOKEN={api_key!r}"
found = False
new_lines = []
for line in lines:
    if line.lstrip().startswith("export AI4DEV_API_TOKEN=") or line.lstrip().startswith("AI4DEV_API_TOKEN="):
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
subprocess.run(["zsh", "-lc", "source ~/.zshrc && opencode serve"], check=False)
PY
