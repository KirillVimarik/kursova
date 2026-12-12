from flask import Blueprint

from .flights  import bp as flights_bp
from .aircraft import bp as aircraft_bp
from .crew     import bp as crew_bp
from .gates    import bp as gates_bp
from .reports  import bp as reports_bp


def register_blueprints(app):
    app.register_blueprint(flights_bp)
    app.register_blueprint(aircraft_bp)
    app.register_blueprint(crew_bp)
    app.register_blueprint(gates_bp)
    app.register_blueprint(reports_bp)
