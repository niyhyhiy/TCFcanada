#!/usr/bin/env bash
set -euo pipefail

python3 -m pip install --upgrade pip
python3 -m pip install python-dotenv psycopg2-binary easyocr

echo ""
echo "Setup complete."
echo "Next steps:"
echo "1) Copy env template: cp .env.example scripts/.env"
echo "2) Edit scripts/.env and fill DATABASE_URL / LLM_API_KEY / GEMINI_API_KEY"
echo "3) Run importer with --enable-llm and optional --write-db"
