/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library HybridHospitalWideMortalityFHIRExample version '0.5.8-cibuild'

/*This FHIR-based measure has been derived from CMS844v4.0.0 - QDM 5.6 Specifications*/
/* Refactored from QICore to base FHIR, 2026-12-01 */

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include CQMConceptsExample called CQMConcepts
include CQMElementsExample called CQMElements
include SupplementalDataElementsExample called SDE

codesystem "LOINC": 'http://loinc.org'
codesystem "ActCode": 'http://terminology.hl7.org/CodeSystem/v3-ActCode'
codesystem "Source of Payment Typology": 'https://nahdo.org/sopt'

valueset "Bicarbonate lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/bicarbonate-lab-test'
valueset "Body temperature": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/body-temperature'
valueset "Creatinine lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/creatinine-lab-test'
valueset "Heart Rate": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/heart-rate'
valueset "Hematocrit lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/hematocrit-lab-test'
valueset "Medicare payer": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/medicare-payer'
valueset "Oxygen Saturation by Pulse Oximetry": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/oxygen-saturation-by-pulse-oximetry'
valueset "Platelet count lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/platelet-count-lab-test'
valueset "Sodium lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/sodium-lab-test'
valueset "Systolic Blood Pressure": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/systolic-blood-pressure'
valueset "White blood cells count lab test": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/white-blood-cells-count-lab-test'

code "Birthdate": '21112-8' from "LOINC" display 'Birthdate'
code "IMP": 'IMP' from "ActCode" display 'inpatient encounter'
code "ACUTE": 'ACUTE' from "ActCode" display 'inpatient acute'
code "NONAC": 'NONAC' from "ActCode" display 'inpatient non-acute'
code "OBSENC": 'OBSENC' from "ActCode" display 'Observation Encounter'

parameter "Measurement Period" Interval<DateTime>
  default Interval[@2024-01-01T00:00:00.0, @2025-01-01T00:00:00.0)

context Patient

define "SDE Payer":
  SDE."SDE Payer"

define "SDE Sex":
  SDE."SDE Sex"

define "Initial Population":
  "Inpatient Encounters"

/*
@comment: Groups inpatient encounters with any immediately prior observation or emergency department
encounters into hospitalization events (see CQMElementsExample."Hospitalization Encounters"), keeping
those that end with an inpatient encounter.
*/
define "Hospitalization Encounter":
  ( CQMElements."Hospitalization Encounters" (
      CQMElements."Inpatient Encounter"
        union CQMElements."Observation Encounter"
        union CQMElements."Emergency Department Encounter"
    )
  ) HospitalizationEncounter
    where HospitalizationEncounter.type in CQMConcepts."Encounter Inpatient"

define "Inpatient Encounters":
  from
    "Hospitalization Encounter" InpatientEncounter,
    [FHIR.Coverage: "Medicare payer"] MedicarePayer
    where ( InpatientEncounter.class ~ "IMP"
        or InpatientEncounter.class ~ "ACUTE"
        or InpatientEncounter.class ~ "NONAC"
        or InpatientEncounter.class ~ "OBSENC"
    )
      and AgeInYearsAt(date from start of InpatientEncounter.period) in Interval[65, 94]
      and InpatientEncounter.hospitalizationLengthOfStay() < 365
      and InpatientEncounter.period ends during day of "Measurement Period"
    return InpatientEncounter
/*Inpatient encounter initially listed as AMB class; changed this to inpatient classes as discussed with CORE team- AM*/

define "Results":
  flatten {
    //First physical exams (vital signs)
    "FirstPhysicalExamWithEncounterId"([FHIR.Observation: "Heart Rate"], 'FirstHeartRate'),
    "FirstPhysicalExamWithEncounterId"([FHIR.Observation: "Systolic Blood Pressure"], 'FirstSystolicBP'),
    "FirstPhysicalExamWithEncounterId"([FHIR.Observation: "Body temperature"], 'FirstTemperature'),
    "FirstPhysicalExamWithEncounterId"([FHIR.Observation: "Oxygen Saturation by Pulse Oximetry"], 'FirstO2Saturation'),
    //First lab tests
    "FirstLabTestWithEncounterId"([FHIR.Observation: "Hematocrit lab test"], 'FirstHematocrit'),
    "FirstLabTestWithEncounterId"([FHIR.Observation: "Platelet count lab test"], 'FirstPlateletCount'),
    "FirstLabTestWithEncounterId"([FHIR.Observation: "White blood cells count lab test"], 'FirstWhiteBloodCell'),
    "FirstLabTestWithEncounterId"([FHIR.Observation: "Sodium lab test"], 'FirstSodium'),
    "FirstLabTestWithEncounterId"([FHIR.Observation: "Bicarbonate lab test"], 'FirstBicarbonate'),
    "FirstLabTestWithEncounterId"([FHIR.Observation: "Creatinine lab test"], 'FirstCreatinine')
  }

define function "FirstLabTestWithEncounterId"(labList List<FHIR.Observation>, ccde String):
  "Inpatient Encounters" Encounter
    let FirstLab: First(labList Lab
        where Lab.issued is not null
          and Lab.issued during Interval[start of Encounter.period - 1440 minutes, start of Encounter.period + 1440 minutes]
          and Lab.status in { 'final', 'amended', 'preliminary' }
          and Lab.value is not null
        sort by issued
    )
    return '\r\n' & ccde & ',' & Encounter.id & ',' & ToString(FirstLab.value as Quantity) & ',' & ToString(FirstLab.issued)

define function "FirstPhysicalExamWithEncounterId"(examList List<FHIR.Observation>, ccde String):
  "Inpatient Encounters" Encounter
    let FirstExam: First(examList Exam
        where start of Exam.effective.toInterval() is not null
          and start of Exam.effective.toInterval() during Interval[start of Encounter.period - 1440 minutes, start of Encounter.period + 120 minutes]
          and Exam.status in { 'final', 'amended', 'preliminary' }
          and Exam.value is not null
        sort by start of effective.toInterval()
    )
    return '\r\n' & ccde & ',' & Encounter.id & ' , ' & ToString(FirstExam.value as Quantity) & ',' & ToString(start of FirstExam.effective.toInterval())
