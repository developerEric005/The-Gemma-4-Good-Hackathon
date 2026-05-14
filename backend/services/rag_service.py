"""
EdgeClass AI — RAG Pipeline (FAISS)
Load documents → Chunk → Embed → Index → Retrieve
"""
import logging
import os
import re
from pathlib import Path
from typing import List, Optional, Tuple

try:
    import faiss
    import numpy as np
    from sentence_transformers import SentenceTransformer
    _RAG_AVAILABLE = True
except ImportError:
    faiss = None  # type: ignore
    np = None     # type: ignore
    SentenceTransformer = None  # type: ignore
    _RAG_AVAILABLE = False

from config import settings

logger = logging.getLogger(__name__)

FAISS_INDEX_FILE = settings.FAISS_INDEX_PATH.parent / "faiss.index"
CHUNKS_FILE = settings.FAISS_INDEX_PATH.parent / "chunks.txt"
CHUNK_SEPARATOR = "\n<<<CHUNK>>>\n"


class RAGService:
    """Retrieval-Augmented Generation service using FAISS + SentenceTransformers."""

    def __init__(self):
        self.encoder = None
        self.dimension = 384  # default
        self.index = None
        self.chunks: List[str] = []
        if not _RAG_AVAILABLE:
            logger.warning("FAISS/sentence-transformers not installed — RAG disabled.")
            logger.warning("Run: pip install faiss-cpu sentence-transformers")
            return
        logger.info("Loading embedding model...")
        self.encoder = SentenceTransformer(settings.EMBEDDING_MODEL)
        self.dimension = self.encoder.get_sentence_embedding_dimension()
        self._load_or_create_index()

    # ── Index Management ───────────────────────────────────────────────────────

    def _load_or_create_index(self):
        if not _RAG_AVAILABLE:
            return
        if FAISS_INDEX_FILE.exists() and CHUNKS_FILE.exists():
            self.index = faiss.read_index(str(FAISS_INDEX_FILE))
            self.chunks = CHUNKS_FILE.read_text(encoding="utf-8").split(CHUNK_SEPARATOR)
            self.chunks = [c for c in self.chunks if c.strip()]
            logger.info(f"✅ Loaded FAISS index with {len(self.chunks)} chunks.")
        else:
            self.index = faiss.IndexFlatL2(self.dimension)
            logger.info("Created new FAISS index.")

    def _save_index(self):
        FAISS_INDEX_FILE.parent.mkdir(parents=True, exist_ok=True)
        faiss.write_index(self.index, str(FAISS_INDEX_FILE))
        CHUNKS_FILE.write_text(CHUNK_SEPARATOR.join(self.chunks), encoding="utf-8")

    # ── Document Loading ───────────────────────────────────────────────────────

    def load_pdf(self, pdf_path: Path) -> int:
        """Load and index a PDF file. Returns number of chunks added."""
        try:
            from pypdf import PdfReader
            reader = PdfReader(str(pdf_path))
            text = "\n".join(
                page.extract_text() or "" for page in reader.pages
            )
            return self._index_text(text, source=pdf_path.name)
        except Exception as e:
            logger.error(f"Error loading PDF {pdf_path}: {e}")
            return 0

    def load_text_file(self, txt_path: Path) -> int:
        """Load and index a plain text file."""
        try:
            text = txt_path.read_text(encoding="utf-8", errors="ignore")
            return self._index_text(text, source=txt_path.name)
        except Exception as e:
            logger.error(f"Error loading text {txt_path}: {e}")
            return 0

    def load_all_documents(self) -> int:
        """Scan DOCUMENTS_DIR and index every PDF/TXT."""
        total = 0
        doc_dir = settings.DOCUMENTS_DIR
        if not doc_dir.exists():
            return 0
        for fpath in doc_dir.iterdir():
            if fpath.suffix.lower() == ".pdf":
                total += self.load_pdf(fpath)
            elif fpath.suffix.lower() in (".txt", ".md"):
                total += self.load_text_file(fpath)
        return total

    # ── Chunking ───────────────────────────────────────────────────────────────

    def _chunk_text(self, text: str) -> List[str]:
        """Split text into overlapping chunks."""
        text = re.sub(r'\s+', ' ', text).strip()
        size = settings.CHUNK_SIZE
        overlap = settings.CHUNK_OVERLAP
        words = text.split()
        chunks = []
        i = 0
        while i < len(words):
            chunk = " ".join(words[i: i + size])
            if chunk.strip():
                chunks.append(chunk)
            i += size - overlap
        return chunks

    # ── Indexing ───────────────────────────────────────────────────────────────

    def _index_text(self, text: str, source: str = "") -> int:
        if not _RAG_AVAILABLE:
            return 0
        chunks = self._chunk_text(text)
        if not chunks:
            return 0

        # Prepend source tag to each chunk for traceability
        tagged = [f"[{source}] {c}" for c in chunks]
        embeddings = self.encoder.encode(tagged, show_progress_bar=False)
        embeddings = np.array(embeddings, dtype="float32")

        self.index.add(embeddings)
        self.chunks.extend(tagged)
        self._save_index()
        logger.info(f"Indexed {len(chunks)} chunks from {source}.")
        return len(chunks)

    # ── Retrieval ──────────────────────────────────────────────────────────────

    def retrieve(self, query: str, top_k: int = None) -> List[Tuple[str, float]]:
        """
        Find the top-k most relevant chunks for a query.
        Returns list of (chunk_text, distance) tuples.
        """
        if not _RAG_AVAILABLE or self.encoder is None or self.index is None:
            return []

        if top_k is None:
            top_k = settings.TOP_K_RESULTS

        if self.index.ntotal == 0:
            return []

        q_emb = self.encoder.encode([query], show_progress_bar=False)
        q_emb = np.array(q_emb, dtype="float32")

        distances, indices = self.index.search(q_emb, min(top_k, self.index.ntotal))
        results = []
        for dist, idx in zip(distances[0], indices[0]):
            if idx != -1:
                results.append((self.chunks[idx], float(dist)))
        return results

    def get_context(self, query: str) -> Tuple[str, List[str]]:
        """
        Retrieve relevant context and return it as a formatted string.
        Returns (context_string, list_of_source_names).
        """
        hits = self.retrieve(query)
        if not hits:
            return "", []

        context_parts = []
        sources = []
        for chunk, dist in hits:
            context_parts.append(chunk)
            # Extract source tag
            m = re.match(r'^\[([^\]]+)\]', chunk)
            if m:
                src = m.group(1)
                if src not in sources:
                    sources.append(src)

        context = "\n\n---\n\n".join(context_parts)
        return context, sources

    @property
    def total_chunks(self) -> int:
        return len(self.chunks)


# ── Singleton ──────────────────────────────────────────────────────────────────

_rag_instance: Optional[RAGService] = None


def get_rag() -> RAGService:
    global _rag_instance
    if _rag_instance is None:
        _rag_instance = RAGService()
    return _rag_instance
