/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library DischargedonAntithromboticTherapyFHIRExample version '0.5.7-cibuild'

/* based upon FHIR library DischargedonAntithromboticTherapyFHIR4 version '0.4.000' */
/* 2023 AU */
/* Refactored from QICore to base FHIR, 2026-12-01 */

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include CQMElementsExample called CQMElements
include SupplementalDataElementsExample called SDE
include TJCOverallExample called TJC

valueset "Antithrombotic Therapy for Ischemic Stroke": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/antithrombotic-therapy-for-ischemic-stroke'
valueset "Medical Reason For Not Providing Treatment": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/medical-reason-for-not-providing-treatment'
valueset "Patient Refusal": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/patient-refusal'
valueset "Pharmacological Contraindications For Antithrombotic Therapy": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/pharmacological-contraindications-for-antithrombotic-therapy'

parameter "Measurement Period" Interval<DateTime>
  default Interval[@2024-01-01T00:00:00.0, @2025-01-01T00:00:00.0)

context Patient

define "Initial Population":
  TJC."Encounter with Principal Diagnosis and Age"

define "Denominator":
  TJC."Ischemic Stroke Encounter"

define "Denominator Exclusions":
  TJC."Ischemic Stroke Encounters with Discharge Disposition"
    union "Encounter with Comfort Measures during Hospitalization for Patients with Documented Ischemic Stroke"

define "Encounter with Comfort Measures during Hospitalization for Patients with Documented Ischemic Stroke":
  "Denominator" IschemicStrokeEncounter
    with TJC."Intervention Comfort Measures" ComfortMeasure
      such that ComfortMeasure.relevantDate during IschemicStrokeEncounter.hospitalization()

define "Numerator":
  TJC."Ischemic Stroke Encounter" IschemicStrokeEncounter
    with "Antithrombotic Therapy at Discharge" DischargeAntithrombotic
      such that DischargeAntithrombotic.authoredOn during IschemicStrokeEncounter.period

/*
Supporting evidence for the Numerator: the population basis is Encounter, so supporting evidence is a
function that takes the encounter, in the same way as a measure observation function.
*/
define function "Discharge Antithrombotic Therapy"(encounter FHIR.Encounter):
  "Antithrombotic Therapy at Discharge" DischargeAntithrombotic
    where DischargeAntithrombotic.authoredOn during encounter.period

define "Antithrombotic Therapy at Discharge":
  [FHIR.MedicationRequest: "Antithrombotic Therapy for Ischemic Stroke"] Antithrombotic
    where ( Antithrombotic.isCommunity()
        or Antithrombotic.isDischarge()
    )
      and Antithrombotic.status in { 'active', 'completed' }
      and Antithrombotic.intent in { 'order', 'original-order', 'reflex-order', 'filler-order', 'instance-order' }
      and Antithrombotic.doNotPerform is not true

define "Denominator Exceptions":
  "Encounter with Documented Reason for No Antithrombotic At Discharge"
    union "Encounter with Pharmacological Contraindications for Antithrombotic Therapy at Discharge"

define "Encounter with Documented Reason for No Antithrombotic At Discharge":
  TJC."Ischemic Stroke Encounter" IschemicStrokeEncounter
    with "Reason for Not Giving Antithrombotic at Discharge" NoDischargeAntithrombotic
      such that NoDischargeAntithrombotic.authoredOn during IschemicStrokeEncounter.period

/*
@comment: The exception requires a documented reason, so this uses a MedicationRequest documented as not
to be performed (doNotPerform = true) with a reason, rather than absence of evidence.
*/
define "Reason for Not Giving Antithrombotic at Discharge":
  [FHIR.MedicationRequest: "Antithrombotic Therapy for Ischemic Stroke"] NoAntithromboticDischarge
    where NoAntithromboticDischarge.doNotPerform is true
      and ( NoAntithromboticDischarge.reasonCode in "Medical Reason For Not Providing Treatment"
          or NoAntithromboticDischarge.reasonCode in "Patient Refusal"
      )
      and ( NoAntithromboticDischarge.isCommunity()
          or NoAntithromboticDischarge.isDischarge()
      )
      and NoAntithromboticDischarge.intent in { 'order', 'original-order', 'reflex-order', 'filler-order', 'instance-order' }

define "Encounter with Pharmacological Contraindications for Antithrombotic Therapy at Discharge":
  TJC."Ischemic Stroke Encounter" IschemicStrokeEncounter
    with "Pharmacological Contraindications for Antithrombotic Therapy at Discharge" DischargePharmacological
      such that DischargePharmacological.authoredOn during IschemicStrokeEncounter.period

define "Pharmacological Contraindications for Antithrombotic Therapy at Discharge":
  [FHIR.MedicationRequest: "Pharmacological Contraindications For Antithrombotic Therapy"] Pharmacological
    where ( Pharmacological.isCommunity()
        or Pharmacological.isDischarge()
    )
      and Pharmacological.status in { 'active', 'completed' }
      and Pharmacological.intent in { 'order', 'original-order', 'reflex-order', 'filler-order', 'instance-order' }
      and Pharmacological.doNotPerform is not true

define "SDE Payer":
  SDE."SDE Payer"

define "SDE Sex":
  SDE."SDE Sex"
