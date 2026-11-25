"""CI-only schema/YAML validation. No runtime dependency or model download."""
import json
from pathlib import Path
import yaml
from jsonschema import Draft202012Validator, FormatChecker

root = Path(__file__).resolve().parents[1]
for folder in ('profiles', 'config', 'gateway/examples', '.github/workflows'):
    for path in (root / folder).glob('*.yaml'):
        yaml.safe_load(path.read_text(encoding='utf-8-sig'))
    for path in (root / folder).glob('*.yml'):
        yaml.safe_load(path.read_text(encoding='utf-8-sig'))
schema = json.loads((root / 'node/schemas/inventory.schema.json').read_text())
Draft202012Validator.check_schema(schema)
validator = Draft202012Validator(schema, format_checker=FormatChecker())
example = json.loads((root / 'node/schemas/inventory.example.json').read_text())
validator.validate(example)
for key, value in [('nodeId', 'not-a-uuid'), ('state', 'unknown'), ('activeRequests', -1)]:
    invalid = {**example, key: value}
    assert list(validator.iter_errors(invalid)), f'Schema accepted invalid {key}'
private = root / '.nexus/inventory.json'
if private.exists():
    validator.validate(json.loads(private.read_text(encoding='utf-8-sig')))
print('PASS: YAML, JSON schema, positive and negative contract fixtures')
