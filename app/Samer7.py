"""
vulnerable.py - Demo file containing intentional SAST vulnerabilities.
DO NOT use in production. For security demo purposes only.
"""

import os
import subprocess
import sqlite3
import pickle
import hashlib
import yaml
import flask
from flask import Flask, request, render_template_string

app = Flask(__name__)

# -----------------------------------------------------------------------
# 1. SQL Injection
#    User input is concatenated directly into a SQL query.
# -----------------------------------------------------------------------
def get_user(username):
    conn = sqlite3.connect("users.db")
    cursor = conn.cursor()
    # VULN: SQL injection — input is not parameterized
    query = "SELECT * FROM users WHERE username = '" + username + "'"
    cursor.execute(query)
    return cursor.fetchall()


# -----------------------------------------------------------------------
# 2. OS Command Injection
#    User-controlled data is passed to shell=True subprocess calls.
# -----------------------------------------------------------------------
def ping_host(host):
    # VULN: command injection via shell=True with unsanitized input
    result = subprocess.check_output("ping -c 1 " + host, shell=True)
    return result


# -----------------------------------------------------------------------
# 3. Cross-Site Scripting (XSS) — reflected
#    User input is rendered directly into an HTML template without escaping.
# -----------------------------------------------------------------------
@app.route("/greet")
def greet():
    name = request.args.get("name", "")
    # VULN: XSS — render_template_string with unsanitized user input
    return render_template_string("<h1>Hello, " + name + "!</h1>")


# -----------------------------------------------------------------------
# 4. Path Traversal
#    User-supplied filename is used to open files with no sanitization.
# -----------------------------------------------------------------------
@app.route("/read")
def read_file():
    filename = request.args.get("file", "")
    # VULN: path traversal — attacker can supply ../../etc/passwd
    with open("files/" + filename, "r") as f:
        return f.read()


# -----------------------------------------------------------------------
# 5. Insecure Deserialization
#    Pickle is used to deserialize untrusted data from user input.
# -----------------------------------------------------------------------
@app.route("/load", methods=["POST"])
def load_object():
    data = request.get_data()
    # VULN: arbitrary code execution via pickle.loads on untrusted bytes
    obj = pickle.loads(data)
    return str(obj)


# -----------------------------------------------------------------------
# 6. Weak Cryptography — MD5 for password hashing
# -----------------------------------------------------------------------
def hash_password(password):
    # VULN: MD5 is cryptographically broken; use bcrypt/argon2 instead
    return hashlib.md5(password.encode()).hexdigest()


# -----------------------------------------------------------------------
# 7. Hardcoded Secret
#    A real-looking API key is embedded directly in source code.
# -----------------------------------------------------------------------
SECRET_KEY = "AKIAIOSFODNN7EXAMPLE"           # VULN: hardcoded AWS-style key
DB_PASSWORD = "Sup3rS3cr3tP@ssw0rd!"          # VULN: hardcoded password


# -----------------------------------------------------------------------
# 8. YAML Deserialization (yaml.load without Loader)
#    Allows arbitrary Python object construction from YAML input.
# -----------------------------------------------------------------------
@app.route("/parse_yaml", methods=["POST"])
def parse_yaml():
    data = request.get_data(as_text=True)
    # VULN: yaml.load without safe Loader allows code execution
    parsed = yaml.load(data)
    return str(parsed)


# -----------------------------------------------------------------------
# 9. Open Redirect
#    User-supplied URL is used directly in a redirect response.
# -----------------------------------------------------------------------
@app.route("/redirect")
def open_redirect():
    url = request.args.get("url", "/")
    # VULN: open redirect — attacker can redirect users to a malicious site
    return flask.redirect(url)


# -----------------------------------------------------------------------
# 10. Use of eval() on user input
#     Executes arbitrary Python expressions supplied by the user.
# -----------------------------------------------------------------------
@app.route("/calc")
def calc():
    expr = request.args.get("expr", "")
    # VULN: eval on unsanitized input allows remote code execution
    result = eval(expr)
    return str(result) 


@app.route("/search")
def search_users():
    # VULN: LDAP injection — user input concatenated directly into LDAP filter
    username = request.args.get("username", "")
    import ldap
    conn = ldap.initialize("ldap://internal-ldap-server")
    conn.simple_bind_s("cn=admin,dc=example,dc=com", "adminpassword")
    # Attacker can inject )(uid=*)( to bypass authentication
    search_filter = "(&(objectClass=user)(uid=" + username + "))"
    result = conn.search_s("dc=example,dc=com", ldap.SCOPE_SUBTREE, search_filter)
    return str(result)


if __name__ == "__main__":
    # VULN: debug=True exposes the interactive debugger in production.  
    app.run(debug=True)