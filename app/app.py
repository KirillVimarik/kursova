"""Entry point for the Flask application."""
from flask import Flask, render_template, redirect, url_for

from .config import Config
from .routes import register_blueprints
from .db import query_all


def create_app() -> Flask:
    app = Flask(__name__,
                static_folder="static",
                template_folder="templates")
    app.secret_key = "dev-secret-change-me"
    app.config.from_object(Config)
    register_blueprints(app)

    @app.get("/")
    def index():
        active = query_all("SELECT * FROM v_active_flights")
        kpis = {
            "flights": query_all("SELECT COUNT(*) AS n FROM flight")[0]["n"],
            "aircraft": query_all("SELECT COUNT(*) AS n FROM aircraft")[0]["n"],
            "crew":    query_all("SELECT COUNT(*) AS n FROM crew")[0]["n"],
            "gates_free":
                query_all("SELECT COUNT(*) AS n FROM gate WHERE status='free'")[0]["n"],
        }
        return render_template("index.html", active=active, kpis=kpis)

    @app.errorhandler(404)
    def not_found(_):
        return render_template("404.html"), 404

    return app


app = create_app()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=Config.DEBUG)
