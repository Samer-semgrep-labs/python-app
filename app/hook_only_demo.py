import subprocess
import sqlite3

# SQL Injection
def get_user(username):
    conn = sqlite3.connect("users.db")
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM users WHERE username = '" + username + "'")
    return cursor.fetchall()

# Command Injection
def run_cmd(cmd):
    return subprocess.check_output(cmd, shell=True)
