#!/usr/bin/env python3
# read-attachment.py — extracts text from a file (PDF, Word, or image)
# Usage: python3 read-attachment.py /path/to/file.pdf
# Returns extracted text (truncated to ~3000 chars) or an instruction for images.

import sys
from pathlib import Path

MAX_CHARS = 3000

IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".gif", ".bmp", ".tiff", ".tif", ".webp"}


def read_pdf(path: Path) -> str:
    """Extract text from a PDF file using pdfplumber.

    Args:
        path: Path to the PDF file.

    Returns:
        Extracted text from all pages.

    Raises:
        SystemExit: If extraction fails.
    """
    import pdfplumber

    try:
        with pdfplumber.open(path) as pdf:
            pages = []
            for page in pdf.pages:
                text = page.extract_text()
                if text:
                    pages.append(text)
            return "\n\n".join(pages)
    except Exception as e:
        print(f"ERROR: Failed to read PDF: {e}")
        sys.exit(1)


def read_docx(path: Path) -> str:
    """Extract text from a Word document using python-docx.

    Args:
        path: Path to the .docx file.

    Returns:
        Extracted text from all paragraphs.

    Raises:
        SystemExit: If extraction fails.
    """
    from docx import Document

    try:
        doc = Document(str(path))
        return "\n".join(p.text for p in doc.paragraphs if p.text.strip())
    except Exception as e:
        print(f"ERROR: Failed to read Word document: {e}")
        sys.exit(1)


def main() -> None:
    """Read a file and print extracted text or image instructions."""
    if len(sys.argv) < 2:
        print("Usage: read-attachment.py <file_path>")
        sys.exit(1)

    path = Path(sys.argv[1])
    if not path.exists():
        print(f"ERROR: File not found: {path}")
        sys.exit(1)

    ext = path.suffix.lower()

    if ext == ".pdf":
        text = read_pdf(path)
    elif ext == ".docx":
        text = read_docx(path)
    elif ext in IMAGE_EXTENSIONS:
        print(f"IMAGE: {path}")
        print("Use the Read tool on this file path to view the image contents.")
        return
    else:
        print(f"ERROR: Unsupported file type: {ext}")
        sys.exit(1)

    if not text.strip():
        print("ERROR: No text could be extracted from the file.")
        sys.exit(1)

    if len(text) > MAX_CHARS:
        text = text[:MAX_CHARS] + "..."

    print(text)


if __name__ == "__main__":
    main()
