"""Blueprint: crew — exercise the M:N flight_crew link."""
from flask import Blueprint, render_template

from ..db import query_all

bp = Blueprint("crew", __name__, url_prefix="/crew")


@bp.get("/")
def index():
    rows = query_all(
        """SELECT c.*, al.iata_code AS airline_code
             FROM crew c JOIN airline al USING(airline_id)
            ORDER BY c.last_name""")
    return render_template("crew.html", crew=rows)
