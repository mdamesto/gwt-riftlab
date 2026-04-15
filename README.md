# GWT RiftLab

Agent Claude Code expert en Riftbound TCG. Coach compétitif, analyste mathématique, chasseur d'edges.

## Ce que fait GWT RiftLab

- **Deck Building** — Construit et optimise des listes compétitives avec des recommandations chiffrées
- **Strategie** — Guides de pilotage, plans de matchup, mulligan, techs par archetype
- **Meta Analysis** — Analyse la meta internationale (gros events), croise les sources, filtre le bruit
- **Lab** — Theorycrafting mathematique : probabilites de tirage, EV, edges sous-exploites, innovation

## Installation

### Prerequis

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installe
- Node.js >= 18
- Python 3.10+
- Git

### Setup en une commande

```bash
git clone https://github.com/ton-user/gwt-riftlab
cd gwt-riftlab
./setup.sh
```

Le script fait tout automatiquement :
1. Installe le skill GWT RiftLab dans Claude Code
2. Verifie la base de cartes (950 cartes) et le rulebook
3. Clone et installe les 3 MCP servers (Wolfram Alpha, Multi-Agent Thinking, MCP Solver)
4. Configure les MCP servers dans le projet

**Seule action manuelle :** le script te demandera une cle Wolfram Alpha (optionnel mais recommande pour les calculs de probabilites). C'est gratuit :
1. Va sur https://developer.wolframalpha.com/
2. Cree un compte
3. Cree une app, copie l'AppID

Apres le setup, **redemarre Claude Code** pour charger les MCP servers.

## Utilisation

Ouvre Claude Code dans le dossier `gwt-riftlab/` et tape :
```
/gwt-riftlab
```

### Exemples

**Deck Building :**
```
Analyse cette liste Jinx aggro et dis-moi comment l'optimiser pour la meta actuelle.
```

**Strategie :**
```
Comment je mulligan avec Jinx aggro contre Garen controle ? Quelles sont les techs a garder ?
```

**Meta Analysis :**
```
C'est quoi l'etat de la meta apres le dernier Regional Qualifier ? Quels decks ont overperform ?
```

**Lab :**
```
Est-ce qu'il y a un edge mathematique a jouer 3 copies de [carte] au lieu de 2 ? Montre-moi les probas.
```

## Mise a jour

### Nouveau set de cartes
```bash
python3 scripts/fetch_cards.py --output data/cards/cards.json
```

### Patch de regles
Telecharge le nouveau PDF depuis https://riftbound.leagueoflegends.com/en-us/news/rules-and-releases/ et remplace `data/rules/core-rules-v1.1.pdf`.

### MCP Servers
```bash
./setup.sh
```
Le script detecte les installations existantes et les met a jour.

## Sources de donnees live

L'agent interroge automatiquement ces sites :
- [riftDecks.com](https://riftdecks.com/) — 95k+ decks, 1445+ tournois, matrice de winrates
- [RiftboundStats.com](https://www.riftboundstats.com/) — 12k+ decklists, 90+ events
- [Hextech Analytics](https://hextechanalytics.com) — tier lists live
- [deckprobability.org](https://deckprobability.org/) — calculateur de probabilites Riftbound

## Stack technique

| Composant | Outil | Role |
|---|---|---|
| Probabilites | Wolfram Alpha MCP | Hypergeometrique, EV, combinatoire |
| Raisonnement | MCP Multi-Agent Thinking | Evaluation multi-perspectives |
| Optimisation | MCP Solver (Z3/MiniZinc) | Sequences optimales prouvees |
| Cartes | 950 cartes JSON (4 sets) | Base locale |
| Regles | Core Rules PDF v1.1 | Reference officielle |
| Meta | riftDecks + RiftboundStats | Donnees live |

## Docs

- [SPEC.md](SPEC.md) — Specification complete (personnalite, actions critiques, architecture)
- [CLAUDE.md](CLAUDE.md) — Instructions pour Claude Code
