# MLOps Lab 6 - Retrieval-Augmented Generation with ChromaDB and Ollama

**Student:** Mohamed Samir Mohamed
**Student ID:** 221002164
**Course:** Machine Learning Operations (AIS477)
**Lab:** Lab 6 - Giving Your LLM a Long-Term Memory

Two small RAG pipelines built from the lab source. Both keep text in ChromaDB and answer questions with a model served by Ollama. The first runs over a four-line company policy file and embeds with a local SentenceTransformers model. The second ingests a whole book, embeds with Ollama, and retrieves several chunks per question.

## Project structure

```
.
├── app/
│   ├── main_simple.py      # Gradio UI for the simple pipeline (port 8000)
│   └── main_advanced.py    # Gradio UI for the advanced pipeline (port 8001)
├── src/
│   ├── ingest.py           # builds db_simple from docs/company_policy.txt
│   ├── ingest_advanced.py  # downloads Frankenstein, chunks it, builds db_advanced
│   └── inspect_db.py       # prints the first rows and a sample of the vectors in db_simple
├── docs/
│   └── company_policy.txt  # the four-line corpus for the simple pipeline
├── requirements.txt
├── run_windows.bat         # one-command setup and launch (Windows)
├── run_mac_linux.sh        # one-command setup and launch (macOS / Linux)
└── REPORT.md               # write-up of the lab
```

The vector stores (`db_simple/`, `db_advanced/`) are generated locally and are not committed.

## Prerequisites

- Python 3.10+
- Ollama installed and running (`ollama serve`, default http://localhost:11434)
- Internet access on the first run: the simple pipeline downloads the all-MiniLM-L6-v2 embedding model (about 90 MB), and the advanced one downloads Frankenstein from Project Gutenberg

## Setup

```bash
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt

ollama pull nomic-embed-text     # embeddings for the advanced pipeline
ollama pull gemma3:4b            # generation model, the one the lab deck names
```

Or skip the manual steps and use the quick start below.

## Quick start (one command)

The two scripts in the repo root do the whole setup: install the requirements, pull both Ollama models, run the simple ingestion, and start the simple app on http://127.0.0.1:8000.

- Windows: `run_windows.bat`
- macOS / Linux: `chmod +x run_mac_linux.sh` once, then `./run_mac_linux.sh`

Each script prints the two commands for the advanced pipeline at the end, because that one has to run in a second terminal while the simple app keeps the first one busy.

## Pipeline 1 - simple RAG over the policy document

Run the ingest step from inside `src/`, because `ingest.py` writes to `../db_simple` and reads `../docs/company_policy.txt` relative to the current directory:

```bash
cd src
python ingest.py                 # prints "Simple ingestion complete!"
cd ..
```

Start the UI and open http://127.0.0.1:8000:

```bash
python app/main_simple.py
```

Ask something like "What is the coffee machine code?". The app retrieves the single closest line, puts it in a prompt, and posts that to Ollama's `/api/generate`. The window shows the answer and the context that was retrieved.

To look at the store without the UI, run `python src/inspect_db.py` from the repo root (it opens `db_simple` relative to the current directory) and it prints the stored ids, documents and the first three numbers of each vector.

## Pipeline 2 - advanced RAG over Frankenstein

```bash
python src/ingest_advanced.py    # downloads pg84.txt, chunks it, embeds with nomic-embed-text
python app/main_advanced.py      # http://127.0.0.1:8001
```

`ingest_advanced.py` resolves `db_advanced` relative to its own file, so it runs from anywhere. It splits the book into roughly 1000-character chunks with 50 characters of overlap, drops chunks of 50 characters or fewer, and adds them to the `frankenstein` collection in batches of 50. The UI retrieves the three closest chunks and sends them to the same generation endpoint. A question that works well is "Who is Henry Clerval?".

## Model name mismatch

The deck names gemma3:4b for generation. The lab archive's app files actually sent `{"model": "qwen3.5:4b"}` to Ollama, and `app/main_advanced.py` still has a comment and a UI description that say Gemma.

This copy follows the deck: both app files send `gemma3:4b`, and the setup pulls that model. If you would rather run the string the archive shipped with, pull it and change the model value back in the `requests.post` call in `app/main_simple.py` and `app/main_advanced.py`. The pulled model and the string in the code have to match, or `/api/generate` answers with a model-not-found error.

## Rerunning the ingest steps

`ingest.py` builds ids as `id_0`, `id_1`, and so on, so a second run against an existing `db_simple` hits duplicate ids in Chroma. Delete the `db_simple` folder, or use a new collection name, before rerunning. The advanced script uses random UUIDs and does not hit that problem, but a rerun adds a second copy of the book, so delete `db_advanced` if you want a clean store.

## Troubleshooting

- Connection refused on localhost:11434: Ollama is not running. Start it with `ollama serve`.
- model not found: pull the exact model string the code asks for, or change the string in the app.
- Address already in use: something else is holding port 8000 or 8001.
- The first ingest takes a minute or two while sentence-transformers downloads the embedding model.

## Results

Screenshots, the answers each pipeline returned, and the discussion are in [REPORT.md](REPORT.md).
