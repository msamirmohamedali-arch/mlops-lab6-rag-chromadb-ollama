#!/usr/bin/env bash
set -e
echo "=== AIS477 Task 7 - Lab 6 (RAG with ChromaDB and Ollama) ==="
pip install -r requirements.txt
ollama pull gemma3:4b
ollama pull nomic-embed-text
( cd src && python ingest.py )
echo "Simple app: http://127.0.0.1:8000"
echo "For the advanced app in a second terminal: python src/ingest_advanced.py && python app/main_advanced.py"
python app/main_simple.py
