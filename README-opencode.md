# Démarrage DevX et OpenCode

Sur le Mac du travail :

```zsh
chmod +x start-opencode.sh
python3 -m pip install --user playwright
python3 -m playwright install chromium
./start-opencode.sh
```

Au premier lancement, le script demande l’URL, les textes des boutons, le titre de l’environnement, le chemin et le nom de la variable distants, le nom de la variable locale, ainsi que la commande finale. Cette configuration non secrète est conservée dans `~/.devx-opencode.conf` et peut être supprimée pour refaire l’assistant.

Le script ouvre Chrome avec un profil séparé. À la première exécution, connecte-toi si nécessaire.

Dans le terminal VS Code, il affiche la commande à exécuter. Copie la valeur de la variable distante et colle-la dans l’invite locale. Le script remplace ou ajoute la variable locale dans `~/.zshrc`, recharge la configuration et lance la commande finale.
