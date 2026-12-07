/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
/*
@description: Common logic for the example Joint Commission stroke measures
@comment: Written against base FHIR R4. Stroke encounters are hospitalization encounters (see
CQMElementsExample."Hospitalization Encounters"), so hospitalization() gives the interval of the whole
hospitalization event, including any immediately prior emergency department or observation encounter.
*/
library TJCOverallExample version '0.5.8-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include CQMConceptsExample called CQMConcepts
include CQMElementsExample called CQMElements

valueset "Comfort Measures": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/comfort-measures'
valueset "Discharge To Acute Care Facility": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/discharge-to-acute-care-facility'
valueset "Discharged to Health Care Facility for Hospice Care": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/discharged-to-health-care-facility-for-hospice-care'
valueset "Discharged to Home for Hospice Care": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/discharged-to-home-for-hospice-care'
valueset "Hemorrhagic Stroke": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/hemorrhagic-stroke'
valueset "Ischemic Stroke": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/ischemic-stroke'
valueset "Left Against Medical Advice": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/left-against-medical-advice'
valueset "Nonelective Inpatient Encounter": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/nonelective-inpatient-encounter'
valueset "Patient Expired": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/patient-expired'

parameter "Measurement Period" Interval<DateTime>
  default Interval[@2024-01-01T00:00:00.0, @2025-01-01T00:00:00.0)

context Patient

define "Nonelective Inpatient Encounter Element":
  [FHIR.Encounter: "Nonelective Inpatient Encounter"] NonElectiveEncounter
    where NonElectiveEncounter.status = 'finished'

define "Non Elective Inpatient Encounter":
  ( CQMElements."Hospitalization Encounters" (
      "Nonelective Inpatient Encounter Element"
        union CQMElements."Observation Encounter"
        union CQMElements."Emergency Department Encounter"
    )
  ) NonElectiveEncounter
    where NonElectiveEncounter.type in "Nonelective Inpatient Encounter"
      and NonElectiveEncounter.period ends during day of "Measurement Period"

define "All Stroke Encounter":
  "Non Elective Inpatient Encounter" NonElectiveEncounter
    let PrincipalDiagnosis: NonElectiveEncounter.principalDiagnosis()
    where PrincipalDiagnosis.code in "Hemorrhagic Stroke"
      or PrincipalDiagnosis.code in "Ischemic Stroke"

define "Encounter with Principal Diagnosis and Age":
  "All Stroke Encounter" AllStrokeEncounter
    where AgeInYearsAt(date from start of AllStrokeEncounter.period) >= 18

define "Ischemic Stroke Encounter":
  "Encounter with Principal Diagnosis and Age" EncounterWithAge
    where EncounterWithAge.principalDiagnosis().code in "Ischemic Stroke"

define "Ischemic Stroke Encounters with Discharge Disposition":
  "Ischemic Stroke Encounter" IschemicStrokeEncounter
    let DischargeDisposition: IschemicStrokeEncounter.hospitalization.dischargeDisposition
    where DischargeDisposition in "Discharge To Acute Care Facility"
      or DischargeDisposition in "Left Against Medical Advice"
      or DischargeDisposition in "Patient Expired"
      or DischargeDisposition in "Discharged to Home for Hospice Care"
      or DischargeDisposition in "Discharged to Health Care Facility for Hospice Care"

define "Intervention Comfort Measures":
  ( [FHIR.ServiceRequest: "Comfort Measures"] ComfortMeasureOrder
      where ComfortMeasureOrder.status in { 'active', 'completed', 'on-hold' }
        and ComfortMeasureOrder.intent in { 'order', 'original-order', 'reflex-order', 'filler-order', 'instance-order' }
        and ComfortMeasureOrder.doNotPerform is not true
      return {
        id: ComfortMeasureOrder.id,
        relevantDate: FHIRHelpers.ToDateTime(ComfortMeasureOrder.authoredOn)
      }
  )
    union ( [FHIR.Procedure: "Comfort Measures"] ComfortMeasurePerformed
        where ComfortMeasurePerformed.status in { 'completed', 'in-progress' }
        return {
          id: ComfortMeasurePerformed.id,
          relevantDate: start of ComfortMeasurePerformed.performed.toInterval()
        }
    )

define "Comfort Measures during Hospitalization":
  "Ischemic Stroke Encounter" IschemicStrokeEncounter
    with "Intervention Comfort Measures" ComfortMeasure
      such that ComfortMeasure.relevantDate during IschemicStrokeEncounter.hospitalization()

define "Encounter with Comfort Measures during Hospitalization":
  "Comfort Measures during Hospitalization"

define fluent function truncateTime(value DateTime):
  DateTime(year from value, month from value, day from value, 0, 0, 0, 0, timezoneoffset from value)

define fluent function calendarDayOfOrDayAfter(startValue DateTime):
  Interval[startValue.truncateTime(), startValue.truncateTime() + 2 days)
