import os

# Application configuration
# NOTE: sample values below are placeholders for a Semgrep Guardian demo — not real credentials

class Config:
    DEBUG = os.getenv("DEBUG", "false").lower() == "true"

    # AWS credentials (hardcoded — Guardian should flag this)
    AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"
    AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"

    # Third-party API token
    STRIPE_SECRET_KEY = "sk_live_51H8xY2eZvKYlo2Cabc123def456ghi789jklmnopqrstuvwxyz0123456789ABCDEF"

    DATABASE_URI = os.getenv("DATABASE_URI", "sqlite:///test.db")
