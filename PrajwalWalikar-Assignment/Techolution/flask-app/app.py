from flask import Flask, jsonify
import random

app = Flask(__name__)

@app.route("/")
def hello():
    return "Hello World"

@app.route("/scale-metric")
def scale_metric():
    return jsonify(value=random.randint(0, 20))

