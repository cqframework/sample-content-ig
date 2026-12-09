/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library HIVViralSuppressionFHIRExample version '0.5.9-cibuild'

/* Refactored from QICore to base FHIR, 2026-12-01 */

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include CQMConceptsExample called CQMConcepts
include SupplementalDataElementsExample called SDE

codesystem "SNOMEDCT": 'http://snomed.info/sct'
codesystem "CPT": 'http://www.ama-assn.org/go/cpt'

valueset "Annual Wellness Visit": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/annual-wellness-visit'
valueset "Face-to-Face Interaction": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/face-to-face-interaction'
valueset "HIV": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/hiv'
valueset "HIV Viral Load": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/hiv-viral-load'
valueset "Home Healthcare Services": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/home-healthcare-services'
valueset "Office Visit": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/office-visit'
valueset "Outpatient Consultation": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/outpatient-consultation'
valueset "Preventive Care Services Established Office Visit, 18 and Up": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/preventive-care-services-established-office-visit-18-and-up'
valueset "Preventive Care Services Initial Office Visit, 18 and Up": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/preventive-care-services-initial-office-visit-18-and-up'
valueset "Preventive Care Services Other": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/preventive-care-services-other'
valueset "Preventive Care Services, Initial Office Visit, 0 to 17": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/preventive-care-services-initial-office-visit-0-to-17'
valueset "Preventive Care, Established Office Visit, 0 to 17": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/preventive-care-established-office-visit-0-to-17'
valueset "Telephone Visits": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/telephone-visits'

code "Below threshold level (qualifier value)": '260988000' from "SNOMEDCT" display 'Below threshold level (qualifier value)'
code "Not detected (qualifier value)": '260415000' from "SNOMEDCT" display 'Not detected (qualifier value)'
/*code "Unlisted preventive medicine service": '99429' from "CPT" display 'Unlisted preventive medicine service'*/
  /*additional info can be found in CQLIT-368*/

parameter "Measurement Period" Interval<DateTime>
  default Interval[@2024-01-01T00:00:00.0, @2025-01-01T00:00:00.0)

context Patient

define "Initial Population":
  "Has Active HIV Diagnosis Before or in First 90 Days of Measurement Period"
    and "Has Qualifying Encounter During First 240 Days of Measurement Period"

define "Denominator":
  "Initial Population"

define "Numerator":
  "Most Recent Viral Load Test During Measurement Period" ViralLoad
    let ViralLoadValue: ViralLoad.value
    return ( ViralLoadValue as Quantity ) < 200 '{copies}/mL'
      or ( ViralLoadValue as CodeableConcept ) ~ "Below threshold level (qualifier value)"
      or ( ViralLoadValue as CodeableConcept ) ~ "Not detected (qualifier value)"

define "Has Active HIV Diagnosis Before or in First 90 Days of Measurement Period":
  exists [FHIR.Condition: "HIV"] HIVDx
    where HIVDx.prevalencePeriod() starts before day of ( start of "Measurement Period" + 90 days )

define "Has Qualifying Encounter During First 240 Days of Measurement Period":
  exists ( [FHIR.Encounter: "Office Visit"]
    union [FHIR.Encounter: "Outpatient Consultation"]
    union [FHIR.Encounter: "Annual Wellness Visit"]
    union [FHIR.Encounter: "Face-to-Face Interaction"]
    union [FHIR.Encounter: "Home Healthcare Services"]
    union [FHIR.Encounter: "Preventive Care Services Established Office Visit, 18 and Up"]
    union [FHIR.Encounter: "Preventive Care Services Initial Office Visit, 18 and Up"]
    union [FHIR.Encounter: "Preventive Care Services, Initial Office Visit, 0 to 17"]
    union [FHIR.Encounter: "Preventive Care, Established Office Visit, 0 to 17"]
    union [FHIR.Encounter: "Telephone Visits"]
    union [FHIR.Encounter: "Preventive Care Services Other"] ) QualifyingEncounter
    where QualifyingEncounter.status = 'finished'
      and QualifyingEncounter.period during day of Interval[start of "Measurement Period", start of "Measurement Period" + 240 days]

define "Most Recent Viral Load Test During Measurement Period":
  Last(
    [FHIR.Observation: "HIV Viral Load"] ViralLoad
      let EffectivePeriod: ViralLoad.effective.toInterval()
      // FHIRCommon latest() does not accept Observation.effective (Timing, instant), so use the end of the
      // effective period, or its start when it has no end
      where ViralLoad.isResulted()
        and Coalesce(end of EffectivePeriod, start of EffectivePeriod) during day of "Measurement Period"
      sort by start of effective.toInterval()
  )

define "SDE Payer":
  SDE."SDE Payer"

define "SDE Sex":
  SDE."SDE Sex"
