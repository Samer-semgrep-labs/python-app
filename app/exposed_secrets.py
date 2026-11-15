"""
exposed_secrets.py - Demo file with intentional hardcoded secrets vulnerabilities.
DO NOT use in production. For security demo purposes only.
"""

import boto3
import openai
import requests

# -----------------------------------------------------------------------
# 1. AWS Access Key & Secret
# -----------------------------------------------------------------------
AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"
AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"

boto3.client(
    "s3",
    aws_access_key_id=AWS_ACCESS_KEY_ID,
    aws_secret_access_key=AWS_SECRET_ACCESS_KEY,
    region_name="us-east-1",
)

# -----------------------------------------------------------------------
# 2. OpenAI API Key
# -----------------------------------------------------------------------
openai.api_key = "sk-proj-A1B2C3D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6"

# -----------------------------------------------------------------------
# 3. GitHub Personal Access Token
# -----------------------------------------------------------------------
GITHUB_TOKEN = "ghp_16C7e42F292c6912E7710c838347Dd6236455Ed"

headers = {"Authorization": f"token {GITHUB_TOKEN}"}
requests.get("https://api.github.com/user", headers=headers)

# -----------------------------------------------------------------------
# 4. Stripe Secret Key
# -----------------------------------------------------------------------
STRIPE_SECRET_KEY = "sk_live_51H2xYzLkfjdslKJHlkjhSDFkljh234LJKHSDF"

# -----------------------------------------------------------------------
# 5. Slack Bot Token
# -----------------------------------------------------------------------
SLACK_BOT_TOKEN = "xoxb-263194920-8957834758-GkXoFC3LKJHSDF234kljhsdf"

# -----------------------------------------------------------------------
# 6. Twilio Account SID & Auth Token
# -----------------------------------------------------------------------
TWILIO_ACCOUNT_SID = "ACdfb7c6f58a4c15f3d9e2b1a0f6e8c4d2"
TWILIO_AUTH_TOKEN  = "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6"

# -----------------------------------------------------------------------
# 7. Database connection string with embedded credentials
# -----------------------------------------------------------------------
DATABASE_URL = "postgresql://admin:SuperS3cr3tP@ssw0rd!@prod-db.internal:5432/appdb"

# -----------------------------------------------------------------------
# 8. JWT Secret
# -----------------------------------------------------------------------
JWT_SECRET = "mySuperSecretJWTKey_DoNotShare_1234567890abcdef"

# -----------------------------------------------------------------------
# 9. Google API Key
# -----------------------------------------------------------------------
GOOGLE_API_KEY = "AIzaSyD-9tSrke72I6e68iGeR5Blmj5AuvkG6j0"

# -----------------------------------------------------------------------
# 10. SendGrid API Key
# -----------------------------------------------------------------------
SENDGRID_API_KEY = "SG.ngeVJo8rSRWIr6SLKJHSDF.Gjsh234KLJHsdflkj234lkjhSDFKLJH"


def send_email(to, subject, body):
    """Send email via SendGrid using hardcoded key."""
    response = requests.post(
        "https://api.sendgrid.com/v3/mail/send",
        headers={"Authorization": f"Bearer {SENDGRID_API_KEY}"},
        json={"to": to, "subject": subject, "body": body},
    )
    return response
