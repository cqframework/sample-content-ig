# Test cases

> These test cases are examples for illustrating how test cases are built in a content IG. They are not
> a test suite for production-quality measures, and the measures they test are examples too.

The test cases under `Measure/` show how test data for a measure is laid out, how expected results are
recorded, and how the terminology a test needs is supplied. They're read by CQL tooling (the VS Code CQL
extension and the CQL language server); the IG Publisher doesn't load them.

## Layout

```text
input/tests/
  config.jsonc                         parameters for running the tests, such as the Measurement Period
  Measure/
    <Library>/                         the measure's main CQL library (the .cql file name)
      <test-case>/                     one folder per test case, named with the patient's id
        Patient-<id>.json              one resource per file, named <ResourceType>-<id>.json
        Encounter-<id>.json
        ...
        MeasureReport-<id>.json        the expected results for the test case
```

- **One folder per test case**, named with the id of the test case's Patient. Every resource in it
  belongs to that patient.
- **One resource per file**, named `<ResourceType>-<id>.json`. Bundles in a test case folder are ignored
  by the tooling, and mixing file name styles in one folder causes files to be skipped.
- **Ids are unique across the test cases** (each is prefixed with the test case name), so that cases can
  be loaded together without collisions.

## Expected results

Each test case has a `MeasureReport` that conforms to the CQM
[test case profile](http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-testcase):

- `modifierExtension` `cqm-isTestCase` marks it as a test case rather than a real report.
- `extension` `cqm-testCaseDescription` says what the test case illustrates.
- `measure`, `subject` and `period` identify the measure, the patient and the measurement period.
- `group.population.count` gives the expected count for each population. For a patient-based measure
  (HIV) a count is 0 or 1. For an episode-based measure (the stroke measure, on Encounter) it is the
  number of encounters.

The expected counts are measure results, after the population rules are applied, not the raw results of
the CQL definitions. For example, in `hiv-encounter-not-finished` the `Numerator` definition is true, but
the patient isn't in the initial population, so the expected numerator count is 0.

Note that the VS Code CQL extension reads the MeasureReport but doesn't compare its counts with the
results; compare them yourself, or with a tool that applies the measure's population rules.

## Terminology

A test runs against the value sets in `input/vocabulary` (read recursively). The example measures use
example value sets that are part of this IG (`input/vocabulary/valueset/ValueSet-*.json`, at
`http://somewhere.org/fhir/uv/mycontentig/ValueSet/...`), so the tests and the published IG use the same
terminology. Each example value set is a short list of codes in its `compose`, which the CQL tooling
expands as it is; a value set defined by rules or filters would need a precomputed `expansion` instead.

The test data uses codes from those value sets, from international code systems (SNOMED CT, LOINC and HL7
terminology). Their codes are illustrative only.

## The test cases

| Measure library | Test case | Illustrates |
| --- | --- | --- |
| HIVViralSuppressionFHIRExample | `hiv-numerator-met` | The basic positive case |
| | `hiv-numerator-not-met` | A result that fails the numerator threshold |
| | `hiv-not-detected` | A coded result (`valueCodeableConcept`) rather than a quantity |
| | `hiv-encounter-not-finished` | A status filter: a cancelled encounter doesn't qualify |
| DischargedonAntithromboticTherapyFHIRExample | `stroke-numerator-met` | Principal diagnosis (`Encounter.diagnosis`, billing, rank 1) and a discharge medication |
| | `stroke-exception-patient-refusal` | Negation with a documented reason (`doNotPerform` with `reasonCode`) |
| | `stroke-exclusion-comfort-measures` | Hospitalization grouping: an emergency department visit just before admission is part of the hospitalization |

## Running them

In VS Code with the CQL extension, open the measure's `.cql` file and choose **Execute CQL** from the
context menu. Results are written to `input/tests/results/`. The `Measurement Period` for each library is
set in `config.jsonc`.
