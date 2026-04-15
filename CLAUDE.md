# GWT RiftLab

Agent expert Riftbound TCG — deck building, stratégie, méta analysis et Lab mathématique.

## Setup

Si l'agent n'est pas encore installé, exécute le script de setup :

```bash
./setup.sh
```

Ce script :
1. Installe le skill GWT RiftLab dans Claude Code
2. Vérifie que la base de cartes et le rulebook sont présents
3. Clone et installe les 3 MCP servers (Wolfram Alpha, Multi-Agent Thinking, MCP Solver)
4. Configure les MCP servers dans `.claude/settings.json`
5. Demande la clé Wolfram Alpha (gratuit, optionnel mais recommandé)

Après le setup, redémarre Claude Code pour charger les MCP servers, puis utilise `/gwt-riftlab` pour lancer l'agent.

## Structure

- `SKILL.md` — Définition de l'agent (personnalité, modes, règles)
- `SPEC.md` — Spécification complète du projet
- `data/cards/cards.json` — Base de 950 cartes Riftbound (4 sets)
- `data/rules/core-rules-v1.1.pdf` — Rulebook officiel
- `tools/` — MCP servers (installés par setup.sh, gitignored)
- `.env` — Clé Wolfram Alpha (gitignored)

## Mise à jour des cartes

Quand un nouveau set sort :
```bash
pip install requests  # si pas déjà installé
python3 scripts/fetch_cards.py --output data/cards/cards.json
```

## MCP Servers utilisés

- **Wolfram Alpha** — calculs de probabilités (hypergeométrique, EV, combinatoire)
- **Multi-Agent Thinking** — raisonnement stratégique multi-perspectives
- **MCP Solver (Z3/MiniZinc)** — optimisation formelle de séquences de jeu
