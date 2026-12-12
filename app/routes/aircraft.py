"""Blueprint: aircraft — list and set service status."""
from flask import Blueprint, render_template, request, redirect, url_for, flash

from ..db import query_all, execute

bp = Blueprint("aircraft", __name__, url_prefix="/aircraft")


@bp.get("/")
def index():
    rows = query_all(
        """SELECT a.*, al.name AS airline_name, al.iata_code AS airline_code
             FROM aircraft a
             JOIN airline al USING(airline_id)
            ORDER BY a.registration""")
    return render_template("aircraft.html", aircraft=rows)


@bp.post("/<int:aircraft_id>/status")
def set_status(aircraft_id):
    execute("UPDATE aircraft SET status=%s WHERE aircraft_id=%s",
            (request.form["status"], aircraft_id))
    flash("Статус літака оновлено", "success")
    return redirect(url_for("aircraft.index"))
