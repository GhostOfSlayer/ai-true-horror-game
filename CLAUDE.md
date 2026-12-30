# Ο Συνδρομητής: κανόνες για όποιον αλλάζει το παιχνίδι

Godot 4.6.3, GL Compatibility, οριζόντια οθόνη κινητού 1600×720. Android, Web (iPhone/υπολογιστής), Windows. Όλος ο κώδικας στο `game/`.

## Πού είναι τι
- `scripts/main.gd` κατάσταση και καρέ, `story.gd` τα 10 κεφάλαια, `data.gd` διάλογοι, `lang_en.gd` αγγλικά, `hud.gd` οθόνες, `plan.gd` κάτοψη, `world.gd` φώτα, πόρτες, αντικείμενα, `level.gd` ο χώρος από το Blender, `person.gd` άνθρωποι, `subscriber.gd` το τέρας, `scares.gd` τρομάγματα, `app.gd` έκδοση και ενημερώσεις.
- `tools/blender/` φτιάχνει τα πάντα: `make_level.py` + `rooms.py` (όροφος και ψημένο φως, ~10 λεπτά), `make_things.py` (πόρτες, τηλέφωνα), `make_surfaces.py` + `make_panel.py` (υφές), `make_people.py` + `scanmask.py` + `anim.py` (άνθρωποι), `make_subscriber.py` + `subanim.py` (τέρας). Τα σαρωμένα υλικά κατεβαίνουν με `fetch.sh` και `fetch_ph.py`.

## Κανόνες
- Κάθε νέο ελληνικό κείμενο θέλει και αγγλικό στο `lang_en.gd`.
- Κάθε λάμπα είναι ψημένη σε ένα από τρία κανάλια. Αν αλλάξει γεωμετρία στο `make_level.py` ή στο `rooms.py`, ξαναψήνεται όλος ο όροφος.
- Μετά από κάθε εξαγωγή του Blender: `python3 tools/slim.py` (brotli στα πλέγματα, ελαφρύτερες υφές). Τα `anim.py`/`subanim.py` διαβάζουν και τις δύο μορφές, θέλουν `brotli` στο Python του Blender.
- Οι ομιλίες είναι αρχεία στο `game/voice/`, με όνομα από το (ποιος|κείμενο). Αν αλλάξει ατάκα: `godot --headless --path . -s tools/lines.gd -- lines.json` και `python3 tools/make_voices.py <μοντέλο Supertonic 3> lines.json` (φτιάχνει μόνο όσες λείπουν, σβήνει τις παλιές).
- Στα φορητά μετράει η ταχύτητα: τα έξτρα εφέ (`_rich` στο `main.gd`) μόνο σε υπολογιστή.
- Ποτέ στο repo: κλειδιά υπογραφής, κωδικοί.
- Σε νέα έκδοση ανεβαίνουν μαζί `VERSION`/`CODE` στο `app.gd`, το `export_presets.cfg` και το `version.json`.

## Έλεγχοι (από το `game/`)
- `godot --headless --path . -s tools/touch.gd` κουμπιά και μικρόφωνο
- `godot --headless --path . -s tools/bots.gd -- good careful 0` ολόκληρο παιχνίδι. Τέλη: good, bad, alone. Στυλ: careful, reckless, learner.
- `xvfb-run godot --path . --rendering-driver opengl3 -s tools/shots.gd -- /tmp/shots corr near_manos` εικόνες
