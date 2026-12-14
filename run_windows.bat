@echo off
echo === AIS477 Task 7 - Lab 6 (RAG with ChromaDB and Ollama) ===
echo.
echo [1/4] Installing Python packages...
pip install -r requirements.txt
echo.
echo [2/4] Pulling Ollama models (this can take a few minutes)...
ollama pull gemma3:4b
ollama pull nomic-embed-text
echo.
echo [3/4] Ingesting the policy document...
cd src
python ingest.py
cd ..
echo.
echo [4/4] Starting the SIMPLE app on http://127.0.0.1:8000
echo Leave this window open. For the advanced app, open a second window and run:
echo    python src/ingest_advanced.py
echo    python app/main_advanced.py
python app/main_simple.py
