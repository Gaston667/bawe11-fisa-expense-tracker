FROM python:3.12-slim

# Prevent Python from writing .pyc files and buffering stdout/stderr
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    EXPENSE_TRACKER_DATABASE=/app/data/expense_tracker.db

WORKDIR /app

# Install Python dependencies and Gunicorn for production
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt gunicorn

# Copy application source
COPY src/ ./src/

# Create a non-root user and persistent data directory for SQLite
RUN adduser --disabled-password --gecos "" appuser \
    && mkdir -p /app/data /app/instance \
    && chown -R appuser:appuser /app

USER appuser

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/login', timeout=3)" || exit 1

# Use 1 worker with 4 threads to avoid SQLite write-lock contention while staying lightweight
CMD ["gunicorn", "--chdir", "/app/src", "--bind", "0.0.0.0:5000", "--workers", "1", "--threads", "4", "app:app"]
