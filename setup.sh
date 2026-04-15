#!/bin/bash
set -e

# ============================================================================
# GWT RiftLab — Setup automatique
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TOOLS_DIR="$SCRIPT_DIR/tools"
CLAUDE_DIR="$SCRIPT_DIR/.claude"
SKILLS_DIR="$HOME/.claude/skills"

echo ""
echo "============================================"
echo "  GWT RiftLab — Installation"
echo "============================================"
echo ""

# ----------------------------------------------------------------------------
# 0. Vérifier les prérequis
# ----------------------------------------------------------------------------
echo "[0/5] Vérification des prérequis..."

MISSING=""

if ! command -v git &>/dev/null; then
    MISSING="$MISSING git"
fi
if ! command -v node &>/dev/null; then
    MISSING="$MISSING node"
fi
if ! command -v npm &>/dev/null; then
    MISSING="$MISSING npm"
fi
if ! command -v python3 &>/dev/null; then
    MISSING="$MISSING python3"
fi
if ! command -v pip3 &>/dev/null && ! command -v pip &>/dev/null; then
    MISSING="$MISSING pip"
fi

if [ -n "$MISSING" ]; then
    echo "  ERREUR: outils manquants :$MISSING"
    echo ""
    echo "  Installe-les avant de relancer ./setup.sh :"
    echo "  - git, node, npm : https://nodejs.org/"
    echo "  - python3, pip : https://www.python.org/"
    echo ""
    exit 1
fi

NODE_VERSION=$(node -v | sed 's/v//' | cut -d. -f1)
if [ "$NODE_VERSION" -lt 18 ] 2>/dev/null; then
    echo "  ATTENTION: Node.js $NODE_VERSION détecté, version 18+ recommandée"
fi

echo "  -> git, node, npm, python3, pip OK"

# ----------------------------------------------------------------------------
# 1. Installer le skill dans Claude Code
# ----------------------------------------------------------------------------
echo ""
echo "[1/5] Installation du skill dans Claude Code..."
mkdir -p "$SKILLS_DIR"
if [ -L "$SKILLS_DIR/gwt-riftlab" ]; then
    rm "$SKILLS_DIR/gwt-riftlab"
fi
ln -sf "$SCRIPT_DIR" "$SKILLS_DIR/gwt-riftlab"
echo "  -> Skill installé (symlink)"

# ----------------------------------------------------------------------------
# 2. Vérifier les données locales
# ----------------------------------------------------------------------------
echo ""
echo "[2/5] Vérification des données..."

# Installer requests si nécessaire (pour fetch_cards.py)
python3 -c "import requests" 2>/dev/null || {
    echo "  -> Installation de la lib 'requests' pour le fetch de cartes..."
    pip3 install -q requests 2>/dev/null || pip install -q requests 2>/dev/null
}

if [ -f "$SCRIPT_DIR/data/cards/cards.json" ]; then
    CARD_COUNT=$(python3 -c "import json; print(len(json.load(open('$SCRIPT_DIR/data/cards/cards.json'))))" 2>/dev/null || echo "?")
    echo "  -> Base de cartes OK ($CARD_COUNT cartes)"
else
    echo "  -> Base de cartes MANQUANTE"
    mkdir -p "$SCRIPT_DIR/data/cards"
    if [ -f "$SCRIPT_DIR/scripts/fetch_cards.py" ]; then
        echo "     Récupération depuis le site officiel..."
        python3 "$SCRIPT_DIR/scripts/fetch_cards.py" --output "$SCRIPT_DIR/data/cards/cards.json"
    else
        echo "     ERREUR: script fetch_cards.py non trouvé. Voir README.md."
    fi
fi

if [ -f "$SCRIPT_DIR/data/rules/core-rules-v1.1.pdf" ]; then
    echo "  -> Rulebook OK"
else
    echo "  -> Rulebook MANQUANT — téléchargement..."
    mkdir -p "$SCRIPT_DIR/data/rules"
    curl -sL -o "$SCRIPT_DIR/data/rules/core-rules-v1.1.pdf" \
        "https://riftbound.gg/wp-content/uploads/sites/67/2025/06/Riftbound-Core-Rules-v1.1-100125.pdf"
    if [ -f "$SCRIPT_DIR/data/rules/core-rules-v1.1.pdf" ]; then
        echo "  -> Rulebook téléchargé"
    else
        echo "  -> ERREUR: impossible de télécharger le rulebook"
    fi
fi

# ----------------------------------------------------------------------------
# 3. Installer les MCP Servers
# ----------------------------------------------------------------------------
echo ""
echo "[3/5] Installation des MCP Servers..."
mkdir -p "$TOOLS_DIR"

install_mcp() {
    local name="$1"
    local label="$2"
    local repo="$3"
    local install_cmd="$4"
    local update_cmd="$5"

    echo ""
    echo "  [$name] $label..."
    if [ -d "$TOOLS_DIR/$name" ]; then
        echo "      Déjà installé, mise à jour..."
        cd "$TOOLS_DIR/$name"
        git pull -q 2>&1 || echo "      (git pull failed, continuing with existing version)"
        eval "$update_cmd" 2>&1 || echo "      ATTENTION: mise à jour échouée, vérifiez manuellement"
    else
        git clone -q "$repo" "$TOOLS_DIR/$name" 2>&1 || {
            echo "      ERREUR: impossible de cloner $repo"
            return 1
        }
        cd "$TOOLS_DIR/$name"
        eval "$install_cmd" 2>&1 || echo "      ATTENTION: installation échouée, vérifiez manuellement"
    fi
    echo "      OK"
    cd "$SCRIPT_DIR"
}

install_mcp "wolframalpha-llm-mcp" \
    "Wolfram Alpha MCP (probabilités, calculs)" \
    "https://github.com/Garoth/wolframalpha-llm-mcp" \
    "npm install --silent" \
    "npm install --silent"

install_mcp "mcp-server-mas-sequential-thinking" \
    "MCP Multi-Agent Thinking (raisonnement stratégique)" \
    "https://github.com/FradSer/mcp-server-mas-sequential-thinking" \
    "npm install --silent && npm run build --silent" \
    "npm install --silent && npm run build --silent"

install_mcp "mcp-solver" \
    "MCP Solver Z3/MiniZinc (optimisation formelle)" \
    "https://github.com/szeider/mcp-solver" \
    "pip3 install -q -e . || pip install -q -e ." \
    "pip3 install -q -e . || pip install -q -e ."

# ----------------------------------------------------------------------------
# 4. Configurer la clé Wolfram Alpha
# ----------------------------------------------------------------------------
echo ""
echo "[4/5] Configuration de la clé Wolfram Alpha..."

WOLFRAM_KEY=""
ENV_FILE="$SCRIPT_DIR/.env"

if [ -f "$ENV_FILE" ] && grep -q "WOLFRAM_APP_ID" "$ENV_FILE"; then
    WOLFRAM_KEY=$(grep "WOLFRAM_APP_ID" "$ENV_FILE" | cut -d'=' -f2)
    echo "  -> Clé trouvée dans .env"
elif [ -n "$WOLFRAM_APP_ID" ]; then
    WOLFRAM_KEY="$WOLFRAM_APP_ID"
    echo "  -> Clé trouvée dans l'environnement"
else
    echo ""
    echo "  Pour les calculs de probabilités (hypergeométrique, EV, etc.),"
    echo "  GWT RiftLab utilise Wolfram Alpha (gratuit, 2000 appels/mois)."
    echo ""
    echo "  1. Va sur https://developer.wolframalpha.com/"
    echo "  2. Crée un compte (gratuit)"
    echo "  3. Crée une app et copie l'AppID"
    echo ""
    read -p "  Colle ton AppID Wolfram Alpha (ou Entrée pour skip) : " WOLFRAM_KEY
fi

if [ -n "$WOLFRAM_KEY" ]; then
    echo "WOLFRAM_APP_ID=$WOLFRAM_KEY" > "$ENV_FILE"
    echo "  -> Clé sauvegardée dans .env"
else
    echo "  -> Skip. Tu pourras ajouter ta clé plus tard dans .env"
    echo "     Format: WOLFRAM_APP_ID=ta-clé-ici"
fi

# ----------------------------------------------------------------------------
# 5. Générer la config MCP pour Claude Code
# ----------------------------------------------------------------------------
echo ""
echo "[5/5] Génération de la config MCP..."

mkdir -p "$CLAUDE_DIR"

# Construire le JSON proprement selon la présence de la clé Wolfram
if [ -n "$WOLFRAM_KEY" ]; then
    WOLFRAM_BLOCK=$(cat <<WOLF_EOF
    "wolfram-alpha": {
      "command": "node",
      "args": ["$TOOLS_DIR/wolframalpha-llm-mcp/index.js"],
      "env": { "WOLFRAM_APP_ID": "$WOLFRAM_KEY" },
      "disabled": false
    }
WOLF_EOF
)
else
    WOLFRAM_BLOCK=$(cat <<WOLF_EOF
    "wolfram-alpha": {
      "command": "node",
      "args": ["$TOOLS_DIR/wolframalpha-llm-mcp/index.js"],
      "disabled": true
    }
WOLF_EOF
)
fi

cat > "$CLAUDE_DIR/settings.json" << SETTINGS_EOF
{
  "permissions": {
    "allow": [
      "WebFetch",
      "WebSearch",
      "Read",
      "Glob",
      "Grep"
    ]
  },
  "mcpServers": {
$WOLFRAM_BLOCK,
    "mas-thinking": {
      "command": "node",
      "args": ["$TOOLS_DIR/mcp-server-mas-sequential-thinking/dist/index.js"],
      "disabled": false
    },
    "mcp-solver": {
      "command": "python3",
      "args": ["-m", "mcp_solver"],
      "cwd": "$TOOLS_DIR/mcp-solver",
      "disabled": false
    }
  }
}
SETTINGS_EOF

echo "  -> .claude/settings.json généré"

# ----------------------------------------------------------------------------
# Done
# ----------------------------------------------------------------------------
echo ""
echo "============================================"
echo "  Installation terminée !"
echo "============================================"
echo ""
echo "  Skill:     gwt-riftlab (symlink installé)"
if [ -f "$SCRIPT_DIR/data/cards/cards.json" ]; then
    echo "  Cartes:    $(python3 -c "import json; print(len(json.load(open('$SCRIPT_DIR/data/cards/cards.json'))))" 2>/dev/null || echo '?') cartes"
fi
echo "  Rulebook:  Core Rules v1.1"
echo "  MCP:       Wolfram Alpha + Multi-Agent Thinking + MCP Solver"
echo ""
echo "  IMPORTANT: Redémarre Claude Code pour charger les MCP servers."
echo ""
echo "  Ensuite, ouvre Claude Code dans ce dossier et tape :"
echo "    /gwt-riftlab"
echo ""
if [ -z "$WOLFRAM_KEY" ]; then
    echo "  Note: Wolfram Alpha est désactivé (pas de clé)."
    echo "  Ajoute ta clé dans .env puis relance ./setup.sh"
    echo ""
fi
