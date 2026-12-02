/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
/*
@description: Common terminology and accessor declarations for use with clinical quality measures
@comment: This library is the Concepts layer of the quality measure logic in this implementation guide:
terminology and accessor functions only, with no retrieves. The Elements layer (CQMElementsExample)
builds on it, and measures build on both.

It is written against base FHIR R4 so that it can be used in any jurisdiction. It follows the CMS FHIR
Quality Measure Development guidance for CQMConcepts, adapted to base FHIR: the condition timing
functions read the asserted date from the core condition-assertedDate extension rather than from a
US Core accessor. Several of these functions are being promoted to FHIRCommon 3.0.0.
*/
library CQMConceptsExample version '0.5.7-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

valueset "Emergency Department Visit": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/emergency-department-visit'
valueset "Encounter Inpatient": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/encounter-inpatient'
valueset "Observation Services": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/observation-services'
valueset "Outpatient Surgery Service": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/outpatient-surgery-service'

context Patient

/*
@description: Returns an interval of date values extracted from the input interval of date-time values
@comment: An unknown boundary (an open null boundary, for which `start of` or `end of` returns null) stays
unknown in the result. Note that using a precision specifier such as `day of` in a timing phrase is
preferred to communicate the intent to compare at the day level.
*/
define fluent function toDateInterval(period Interval<DateTime>):
  case
    when period is null then null
    when start of period is null and end of period is null then Interval(null as Date, null as Date)
    when start of period is null then Interval(null as Date, date from end of period]
    when end of period is null then Interval[date from start of period, null as Date)
    else Interval[date from start of period, date from end of period]
  end

/*
@description: Calculates the difference in calendar days between the start and end of the given interval
*/
define fluent function lengthInDays(value Interval<DateTime>):
  difference in days between start of value and end of value

/*
@description: Returns true if the given condition is referenced as a reason for the given encounter
*/
define fluent function isReasonForVisit(condition FHIR.Condition, encounter FHIR.Encounter):
  encounter.reasonReference.references(condition)

/*
@description: Returns a DateTime interval from start to end, with active (ongoing) semantics determined
by the isActive parameter
@comment: The interval returned is closed unless isActive is false and the end is null, so that an
unknown ending boundary is preserved. If isActive is true, the end is ignored, because an active period
is ongoing. Being promoted to FHIRCommon 3.0.0.
*/
define function Period(start System.DateTime, end System.DateTime, isActive System.Boolean):
  if isActive or end is not null then
    Interval[start, if isActive then null else end]
  else
    Interval[start, null)

/*
@description: Returns the asserted date of the given condition, from the core condition-assertedDate extension
*/
define fluent function assertedDate(condition FHIR.Condition):
  condition.ext('http://hl7.org/fhir/StructureDefinition/condition-assertedDate').value as FHIR.dateTime

/*
@description: Returns the normalized prevalence period of the given condition, from onset to abatement
@comment: Use this rather than FHIRCommon 2.0.0's prevalenceInterval(), which mishandles an inactive
condition with no abatement date (https://jira.hl7.org/browse/FHIR-59708). Being promoted to FHIRCommon 3.0.0.
*/
define fluent function prevalencePeriod(condition FHIR.Condition):
  Period(
    start of condition.onset.toInterval(),
    end of condition.abatementInterval(),
    condition.isActive()
  )

/*
@description: Returns the relevant date for the given condition: the earliest onset, else the asserted
date, else the recorded date
@comment: Being promoted to FHIRCommon 3.0.0.
*/
define fluent function relevantDate(condition FHIR.Condition):
  Coalesce(
    start of condition.onset.toInterval(),
    FHIRHelpers.ToDateTime(condition.assertedDate()),
    FHIRHelpers.ToDateTime(condition.recordedDate)
  )

/*
@description: Returns the relevant period for the given condition, from its relevant date through abatement
@comment: Use this in place of prevalencePeriod() when onset may be missing and the asserted or recorded
date should stand in for it. Being promoted to FHIRCommon 3.0.0.
*/
define fluent function relevantPeriod(condition FHIR.Condition):
  Period(
    condition.relevantDate(),
    end of condition.abatementInterval(),
    condition.isActive()
  )
