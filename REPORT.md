> **Report files.** This Markdown file is the source version of the report. The PDF and DOCX versions are delivered separately and are not stored in this repository.

# Lab 6 Report - Retrieval-Augmented Generation with ChromaDB and Ollama

**Student:** Mohamed Samir Mohamed
**Student ID:** 221002164
**Course:** Machine Learning Operations (AIS477)
**Lab:** Lab 6 - Giving Your LLM a Long-Term Memory
**Date:** 14 December 2026

## 1. Objective

The lab builds a retrieval-augmented generation (RAG) pipeline: instead of asking a language model to answer from its training weights, the model is given a few relevant pieces of text with the question and answers from those. The lab does this twice, once with a small corpus and a local embedding model, and once with a full book, chunked and embedded through Ollama, to show how retrieval quality and setup change with scale.

## 2. What was built

A small project with two independent pipelines that share the same shape: ingest documents into a ChromaDB collection, then serve a Gradio chat window that embeds the question, retrieves the closest chunks, and asks a model running in Ollama to answer from them.

| | Pipeline 1 (simple) | Pipeline 2 (advanced) |
|---|---|---|
| Corpus | `docs/company_policy.txt`, 4 lines | *Frankenstein*, Project Gutenberg ebook 84 |
| Chunking | one document per non-empty line | ~1000 characters with 50 characters of overlap, chunks of 50 characters or fewer dropped |
| Embeddings | SentenceTransformers `all-MiniLM-L6-v2`, run in process | Ollama `nomic-embed-text` over the local API |
| Collection | `policy` in `db_simple` | `frankenstein` in `db_advanced` |
| Retrieved per question | 1 document | 3 chunks, joined into one context block |
| Ingestion | `src/ingest.py`, ids `id_0..id_n` | `src/ingest_advanced.py`, random UUIDs, batches of 50 |
| UI | `app/main_simple.py`, port 8000 | `app/main_advanced.py`, port 8001 |
| Generation | Ollama `/api/generate` | Ollama `/api/generate` |

## 3. Pipeline 1 - simple RAG

Setup: dependencies from `requirements.txt`, then `python ingest.py` from `src/`. The script creates a persistent Chroma client on `../db_simple`, sets the embedding function to `all-MiniLM-L6-v2`, reads the policy file, splits it on newlines, and adds the lines with fixed ids. Embedding happens inside `collection.add`, so the vectors are never computed by hand.

_[Screenshot: terminal output of `python src/ingest.py` showing "Simple ingestion complete!"]_

The UI in `app/main_simple.py` opens the same collection with the same embedding function, embeds the question, asks for the single nearest document, and builds the prompt `Context: ... Question: ... Answer:`. It posts that prompt to Ollama's generation endpoint with `stream: false` and shows the answer next to the retrieved context.

_[Screenshot: Gradio window at 127.0.0.1:8000 with the question and the answer]_

Question asked: _[...]_
Answer returned: _[...]_
Context the retriever picked: _[...]_

Because the corpus is four unrelated sentences, retrieval here is effectively a lookup: the question either matches one line or it does not. A question that has no line of its own, such as "Who founded the company and when?", still returns one line, and the model then has to answer from that single line. That is the limit of top-1 retrieval on a tiny corpus.

## 4. Pipeline 2 - advanced RAG

Setup adds one step, `ollama pull nomic-embed-text`, because the embeddings now come from Ollama rather than from a Python library. `src/ingest_advanced.py` downloads `pg84.txt` from Project Gutenberg, splits it with a chunker that breaks on the last newline before the 1000-character mark so words are not cut, keeps 50 characters of overlap between neighbouring chunks so a sentence spanning a boundary is still retrievable, drops very short fragments, and adds the chunks in batches of 50 with random ids.

_[Screenshot: terminal output of `python src/ingest_advanced.py` showing the download, the number of chunks, and the batch progress]_

The UI in `app/main_advanced.py` embeds the question with the same Ollama model, retrieves the three nearest chunks, joins them, and asks the model to answer using only that context. Asking for three chunks rather than one matters on a book-length corpus: a single chunk is often too narrow to answer a question that is spread over a scene.

_[Screenshot: Gradio window at 127.0.0.1:8001 with the question, the answer and the retrieved context]_

Question asked: _[...]_
Answer returned: _[...]_
Retrieved context (summary): _[...]_

## 5. How the two pipelines differ

The pipeline shape is identical; the differences are all in the ingestion and retrieval choices.

- **Embedding backend.** The simple pipeline embeds in process with SentenceTransformers, so it needs no running model server for retrieval and the first run downloads a ~90 MB model. The advanced pipeline asks Ollama for embeddings, which keeps one model server for both embedding and generation but adds a round trip per batch.
- **Granularity.** Lines are already meaningful facts in the policy file, so no chunking is needed. A novel is not, so it is cut into overlapping character windows; the overlap is what keeps meaning across chunk boundaries.
- **Top-k.** One retrieved line is enough when the corpus is one line per fact. A book needs several chunks, because the answer to a character question is usually assembled from more than one passage.
- **Cost of a mistake.** With four lines, a wrong retrieval is visible immediately in the context box. With thousands of chunks, a wrong retrieval produces a confident answer from the wrong part of the book, which is why the advanced prompt says to use only the given context.

## 6. Model name mismatch

The deck names `gemma3:4b` for generation. The app files in the lab archive actually sent `{"model": "qwen3.5:4b"}` to `/api/generate`, and `app/main_advanced.py` still described the generator as Gemma in a comment and in the UI description.

Handling it: this copy of the project follows the deck. Both app files send `gemma3:4b`, and the setup and the run scripts pull that model. The rule that matters either way is that the string in the code and the model pulled into Ollama have to be the same, because a mismatch makes `/api/generate` return an error instead of an answer, which shows up in the UI as "Error".

## 7. Results

_[Screenshot: terminal running both apps, or one screenshot per pipeline]_

| Question | Pipeline | Retrieved | Answer quality |
|---|---|---|---|
| _[...]_ | simple | _[...]_ | _[...]_ |
| _[...]_ | simple | _[...]_ | _[...]_ |
| _[...]_ | advanced | _[...]_ | _[...]_ |
| _[...]_ | advanced | _[...]_ | _[...]_ |

Observations:

- _[...]_
- _[...]_

## 8. What I took away

RAG is mostly a data problem before it is a model problem. The same generation call produced useful answers in both pipelines, and what changed the quality was how the corpus was cut up and how many pieces were retrieved. The advanced pipeline also showed that the embedding model and the generation model can be different services, and that keeping their names straight across the deck, the code and the local model store is part of making the pipeline reproducible.
