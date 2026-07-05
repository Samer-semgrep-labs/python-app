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

    # GitHub personal access token (hardcoded — Guardian should flag this)
    GITHUB_TOKEN = "ghp_wWPw5k4aXcaT4fNP0UcnZwJUVFk6LO0pInd1"

    # Slack bot token (hardcoded — Guardian should flag this)
    SLACK_BOT_TOKEN = "xoxb-2456789012345-2456789012345-AbCdEfGhIjKlMnOpQrStUvWx"

    DATABASE_URI = os.getenv("DATABASE_URI", "sqlite:///test.db")
