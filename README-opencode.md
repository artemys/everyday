# Démarrage DevX et OpenCode

Sur le Mac du travail :

```zsh
chmod +x start-opencode.sh
python3 -m pip install --user playwright
python3 -m playwright install chromium
./start-opencode.sh https://URL-DU-SITE
```

Le script ouvre Chrome avec un profil séparé. À la première exécution, connecte-toi si nécessaire. Il clique sur `Launch Server`, choisit `DevX for Go`, puis clique sur `Start`.

Dans le terminal VS Code, il affiche la commande à exécuter. Copie la valeur de `API_KEY` et colle-la dans l’invite locale. Le script remplace ou ajoute `AI4DEV_API_TOKEN` dans `~/.zshrc`, recharge la configuration et lance `opencode serve`.
