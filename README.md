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
ollama pull qwen3.5:4b           # generation model the code asks for (see the note below)
```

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

The deck names gemma3:4b for generation. Both apps send `{"model": "qwen3.5:4b"}` to Ollama, and `main_advanced.py` still has a comment and a description that say Gemma. Two ways to make it consistent:

1. Leave the code as it is and pull the model it asks for: `ollama pull qwen3.5:4b`.
2. Use the deck's model: `ollama pull gemma3:4b`, then change `qwen3.5:4b` to `gemma3:4b` in the `requests.post` call in both `app/main_simple.py` and `app/main_advanced.py`.

Whichever you pick, the pulled model and the string in the code have to match, or `/api/generate` answers with a model-not-found error.

## Rerunning the ingest steps

`ingest.py` builds ids as `id_0`, `id_1`, and so on, so a second run against an existing `db_simple` hits duplicate ids in Chroma. Delete the `db_simple` folder, or use a new collection name, before rerunning. The advanced script uses random UUIDs and does not hit that problem, but a rerun adds a second copy of the book, so delete `db_advanced` if you want a clean store.

## Troubleshooting

- Connection refused on localhost:11434: Ollama is not running. Start it with `ollama serve`.
- model not found: pull the exact model string the code asks for, or change the string in the app.
- Address already in use: something else is holding port 8000 or 8001.
- The first ingest takes a minute or two while sentence-transformers downloads the embedding model.

## Results

Screenshots, the answers each pipeline returned, and the discussion are in [REPORT.md](REPORT.md).
