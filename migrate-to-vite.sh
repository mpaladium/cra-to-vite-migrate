#!/bin/bash

# =============================================
# 🛠️  SAFE & SMART CRA → Vite Migration Script
# Detects: TypeScript/JavaScript + npm/yarn/yarn berry
# Logs: Only errors to vite-migration-error.log
# =============================================

set -eEuo pipefail

LOG_FILE="vite-migration-error.log"
exec 3>&1  # Save stdout
exec 2> >(tee -a "$LOG_FILE" >&2)  # Redirect stderr to log file

# ------------------------
# Logging Functions
# ------------------------
confirm() {
  read -r -p "${1:-Are you sure?} [y/N] " response
  [[ "$response" =~ ^[Yy]$ ]] || return 1
}

warn() { echo -e "\033[33m⚠️  $1\033[0m" >&3; }
info() { echo -e "\033[36mℹ️  $1\033[0m" >&3; }
success() { echo -e "\033[32m✅ $1\033[0m" >&3; }

trap 'warn "Migration failed. Check $LOG_FILE for error details."' ERR

# ------------------------
# 0. Detect Package Manager
# ------------------------
if [ -f "yarn.lock" ]; then
  if grep -q "__metadata" yarn.lock; then
    PKG_MGR="yarn-berry"
    RUN="yarn dlx"
    INSTALL="yarn install"
  else
    PKG_MGR="yarn"
    RUN="yarn create"
    INSTALL="yarn install"
  fi
else
  PKG_MGR="npm"
  RUN="npm create"
  INSTALL="npm install"
fi

info "Detected package manager: $PKG_MGR"

# ------------------------
# 1. Validate CRA project
# ------------------------
if [ ! -f "package.json" ] || ! grep -q "react-scripts" package.json; then
  warn "This doesn't look like a CRA project."
  confirm "Continue anyway?" || exit 1
fi

# ------------------------
# 2. Git Dirty Check
# ------------------------
if [ -d ".git" ] && [ -n "$(git status --porcelain)" ]; then
  warn "You have uncommitted Git changes."
  confirm "Continue without committing?" || exit 1
fi

# ------------------------
# 3. Detect TS or JS
# ------------------------
if [ -f "tsconfig.json" ] || find src -name "*.tsx" | grep -q .; then
  USE_TS=true
  TEMPLATE="react-ts"
  ENTRY_FILE="main.tsx"
  info "Detected TypeScript project."
else
  USE_TS=false
  TEMPLATE="react"
  ENTRY_FILE="main.jsx"
  info "Detected JavaScript project."
fi

# ------------------------
# 4. Setup Output Directory
# ------------------------
VITE_DIR="vite-migrated"
if [ -d "$VITE_DIR" ]; then
  warn "'$VITE_DIR' already exists."
  confirm "Overwrite it?" || exit 1
  rm -rf "$VITE_DIR"
fi

# ------------------------
# 5. Scaffold Vite Project
# ------------------------
success "Creating new Vite project: $VITE_DIR"
$RUN vite@latest $VITE_DIR -- --template $TEMPLATE >&3
cd $VITE_DIR

$INSTALL >&3

# ------------------------
# 6. Copy CRA Files
# ------------------------
cp -R ../src . 2>/dev/null || warn "No src/ directory found to copy."
rsync -a ../public/ . --exclude=index.html 2>/dev/null || warn "No public/ assets found."

# ------------------------
# 7. Create index.html
# ------------------------
cat > index.html <<EOF
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Vite + React</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/$ENTRY_FILE"></script>
  </body>
</html>
EOF

# ------------------------
# 8. Rename Entry File
# ------------------------
[ "$USE_TS" = true ] && mv src/index.tsx src/main.tsx 2>/dev/null || mv src/index.js src/main.jsx 2>/dev/null || true

# ------------------------
# 9. Create vite.config.js
# ------------------------
cat > vite.config.js <<EOF
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  server: {
    open: true,
  }
})
EOF

# ------------------------
# 10. Update Scripts (fallback if json CLI not installed)
# ------------------------
if command -v npx >/dev/null && npx --yes json -v >/dev/null 2>&1; then
  npx json -I -f package.json -e \
    'this.scripts = { "dev": "vite", "build": "vite build", "preview": "vite preview" }'
else
  warn "'json' CLI not found. Please manually update scripts in package.json:"
  echo '"scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  }'
fi

# ------------------------
# 11. Rename Env Variables
# ------------------------
cp ../.env . 2>/dev/null || warn ".env not found."
[ -f ".env" ] && sed -i.bak 's/^REACT_APP_/VITE_/g' .env

# Replace in files
info "Updating process.env.REACT_APP_ → process.env.VITE_ in src/"
find src -type f \( -name "*.js" -o -name "*.jsx" -o -name "*.ts" -o -name "*.tsx" \) -print0 | \
  xargs -0 sed -i.bak 's/process.env.REACT_APP_/process.env.VITE_/g'

# Cleanup temp .bak files
find src -name "*.bak" -delete
[ -f ".env.bak" ] && rm .env.bak

# ------------------------
# 12. Summary
# ------------------------
success "Migration complete!"

echo -e "👉 Next steps:
   cd $VITE_DIR
   $PKG_MGR run dev"

echo -e "\n🧪 Remember to:"
echo " - Test routing (React Router)"
echo " - Verify .env variable usage"
echo " - Check asset imports (SVGs, images)"
echo " - Setup testing (Vitest/Jest)"
