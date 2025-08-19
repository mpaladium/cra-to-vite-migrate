# CRA to Vite Migration Script

A safe and interactive shell script to migrate your Create React App (CRA) project to Vite, supporting both JavaScript and TypeScript setups.

---

## Features

- **Auto-detects** whether your CRA project uses JavaScript or TypeScript
- **Detects your package manager**: npm, Yarn (classic), or Yarn Berry (v4)
- Copies over your `src` and `public` files safely
- Updates environment variables from `REACT_APP_` → `VITE_`
- Replaces CRA’s `index.html` with Vite-compatible template
- Renames entry point files and updates package scripts
- Logs errors to a file (`vite-migration-error.log`) for easier troubleshooting
- Provides safety prompts and warnings to avoid accidental data loss
- Cross-platform compatible (macOS/Linux)

---

## Requirements

- Node.js and npm/yarn installed
- Existing Create React App project (ideally with a clean Git working directory)

---

## Usage

1. **Download or clone** this repository.

2. Navigate to your CRA project root folder:

   ```bash
   cd path/to/your-cra-project
   ```
3. Make the script executable and run it
```bash
chmod +x migrate-to-vite.sh
./migrate-to-vite.sh
```
4. Follow the prompts. The script will:
    - Detect your project type and package manager
    - Create a new vite-migrated directory with your migrated Vite app
    - Copy over necessary files
    - Update environment variables and package scripts
5. Change into the new directory and start Vite:

```bash
cd vite-migrated
npm run dev   # or yarn dev depending on your package manager
```

## Troubleshooting
    - All errors and warnings are logged in vite-migration-error.log inside the new vite-migrated folder.
    - If the script fails, check the log file for detailed error information.
    - If you don’t have the json CLI installed, update your package.json scripts manually:

```json
"scripts": {
  "dev": "vite",
  "build": "vite build",
  "preview": "vite preview"
}
```

