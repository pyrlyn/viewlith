"""Checks the protocol schema and its fixtures: python3 -m unittest schemas/protocol/conformance_test.py

Adapters in other languages read the same two JSON files.
"""

import json
import unittest
from pathlib import Path

from jsonschema import Draft202012Validator

HERE = Path(__file__).parent
SCHEMA = json.loads((HERE / "1.0.schema.json").read_text("utf-8"))
FIXTURES = json.loads((HERE / "1.0.fixtures.json").read_text("utf-8"))
TYPES = [choice["$ref"].removeprefix("#/$defs/") for choice in SCHEMA["oneOf"]]


def validator(message_type=None):
    """The whole protocol, or one message type: its errors name the field instead of saying that no type matched."""
    if message_type is None:
        return Draft202012Validator(SCHEMA)
    return Draft202012Validator({"$defs": SCHEMA["$defs"], "$ref": f"#/$defs/{message_type}"})


def leaves(error, parent=()):
    """An error and the ones below it, each with its place in the message."""
    place = (*parent, *error.relative_path)
    yield "".join(f"/{step}" for step in place), error.validator
    for inner in error.context:
        yield from leaves(inner, place)


class Protocol(unittest.TestCase):
    def test_the_schema_is_a_schema(self):
        Draft202012Validator.check_schema(SCHEMA)

    def test_every_message_type_has_a_fixture(self):
        self.assertEqual(set(TYPES), {case["message"]["type"] for case in FIXTURES["valid"]})

    def test_valid_messages_are_accepted_and_survive_the_wire(self):
        for case in FIXTURES["valid"]:
            with self.subTest(case["name"]):
                message = case["message"]
                self.assertEqual([], [e.message for e in validator().iter_errors(message)])
                # A Web peer parses every number as a double, so read it back the same way.
                self.assertEqual(message, json.loads(json.dumps(message), parse_int=float))

    def test_every_field_is_required_unless_the_schema_says_otherwise(self):
        for case in FIXTURES["valid"]:
            message = case["message"]
            optional = {"expectedRevision"} if message["type"] == "error" else set()
            for field in message.keys() - optional:
                with self.subTest(case["name"], without=field):
                    shorter = {name: value for name, value in message.items() if name != field}
                    self.assertFalse(validator().is_valid(shorter))

    def test_invalid_messages_are_refused_for_the_stated_reason(self):
        for case in FIXTURES["invalid"]:
            with self.subTest(case["name"]):
                message = case["message"]
                self.assertFalse(validator().is_valid(message))
                known = message["type"] if message["type"] in TYPES else None
                found = [leaf for error in validator(known).iter_errors(message) for leaf in leaves(error)]
                self.assertIn((case["at"], case["rule"]), found)


if __name__ == "__main__":
    unittest.main()
