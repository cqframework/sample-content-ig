/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
/*
@description: Common data elements for use with clinical quality measures
@comment: This library is the Elements layer of the quality measure logic in this implementation guide:
retrieves with their status filters, and the encounter logic built on them. It builds on the Concepts
layer (CQMConceptsExample). Thresholds and populations belong in the measures, not here.

It is written against base FHIR R4 so that it can be used in any jurisdiction. It follows the CMS FHIR
Quality Measure Development guidance for CQMElements, adapted to base FHIR. In particular, hospitalization
logic is based on the "Hospitalization Encounters" function: group the encounters of a hospitalization
event first, then use the hospitalization() accessors on the result, rather than looking back for prior
emergency department or observation encounters from each inpatient encounter.
*/
library CQMElementsExample version '0.5.9-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include CQMConceptsExample called CQMConcepts

context Patient

define "Inpatient Encounter":
  [FHIR.Encounter: CQMConcepts."Encounter Inpatient"] EncounterInpatient
    where EncounterInpatient.status = 'finished'

define "Emergency Department Encounter":
  [FHIR.Encounter: CQMConcepts."Emergency Department Visit"] EncounterEmergency
    where EncounterEmergency.status = 'finished'

define "Observation Encounter":
  [FHIR.Encounter: CQMConcepts."Observation Services"] EncounterObservation
    where EncounterObservation.status = 'finished'

define "Outpatient Surgery Encounter":
  [FHIR.Encounter: CQMConcepts."Outpatient Surgery Service"] OutpatientSurgery
    where OutpatientSurgery.status = 'finished'

/*
@description: For a given set of encounters, returns the "hospitalization" encounter for each hospitalization
event represented
@comment: A hospitalization event is a series of encounters in which each encounter starts no more than an
hour after the end of the previous one, or overlaps it. For each event, the last encounter in the series is
returned as the hospitalization encounter, with every encounter in the series preserved, in order, as a
contained resource (see includedEncounters()). The hospitalization encounter keeps the elements of the last
encounter, including its period, so use hospitalization() for the interval of the event as a whole.

Every series produces a result, including one that does not end with an inpatient encounter, so logic
concerned with inpatient hospitalizations should filter the results on type.
*/
define function "Hospitalization Encounters"(encounters List<FHIR.Encounter>):
  (collapse (encounters E return Interval[start of E.period - 1 hour, end of E.period])) NormalizedPeriod
    let
      includedEncounters: (
        encounters N
          where N.period during NormalizedPeriod
          sort by start of period
      ),
      hospitalizationEncounter: Last(includedEncounters)
    return FHIR.Encounter {
      id: hospitalizationEncounter.id,
      meta: hospitalizationEncounter.meta,
      contained: includedEncounters,
      extension:
        includedEncounters IE
          return FHIR.Extension {
            url: FHIR.uri { value: 'http://cql.hl7.org/transient/StructureDefinition/includedEncounter' },
            value: FHIR.Reference { reference: FHIR.string { value: '#' + IE.id } }
          },
      identifier: hospitalizationEncounter.identifier,
      status: hospitalizationEncounter.status,
      statusHistory: hospitalizationEncounter.statusHistory,
      class: hospitalizationEncounter.class,
      classHistory: hospitalizationEncounter.classHistory,
      type: hospitalizationEncounter.type,
      serviceType: hospitalizationEncounter.serviceType,
      priority: hospitalizationEncounter.priority,
      subject: hospitalizationEncounter.subject,
      episodeOfCare: hospitalizationEncounter.episodeOfCare,
      basedOn: hospitalizationEncounter.basedOn,
      participant: hospitalizationEncounter.participant,
      appointment: hospitalizationEncounter.appointment,
      period: hospitalizationEncounter.period,
      length: hospitalizationEncounter.length,
      reasonCode: hospitalizationEncounter.reasonCode,
      reasonReference: hospitalizationEncounter.reasonReference,
      diagnosis: hospitalizationEncounter.diagnosis,
      account: hospitalizationEncounter.account,
      hospitalization: hospitalizationEncounter.hospitalization,
      location: hospitalizationEncounter.location,
      serviceProvider: hospitalizationEncounter.serviceProvider,
      partOf: hospitalizationEncounter.partOf
    }

/*
@description: Returns the encounters in the hospitalization event, in order by start time, ending with the
hospitalization encounter itself
@comment: Expects an encounter returned from the "Hospitalization Encounters" function. For any other
encounter the result is empty.
*/
define fluent function includedEncounters(encounter FHIR.Encounter):
  (encounter.exts('http://cql.hl7.org/transient/StructureDefinition/includedEncounter')) E
    return singleton from (
      encounter.contained C
        where C is FHIR.Encounter
          and '#' + C.id = (E.value as FHIR.Reference).reference
        return C as FHIR.Encounter
    )

/*
@description: Returns the most recent finished emergency department visit in the hospitalization event, if any
@comment: Expects an encounter returned from the "Hospitalization Encounters" function, called with the
emergency department encounters included.
*/
define fluent function edVisit(encounter FHIR.Encounter):
  Last(
    (encounter.includedEncounters()) IncludedEncounter
      where IncludedEncounter.type in CQMConcepts."Emergency Department Visit"
        and IncludedEncounter.status = 'finished'
  )

/*
@description: Returns the most recent finished observation visit in the hospitalization event, if any
@comment: Expects an encounter returned from the "Hospitalization Encounters" function, called with the
observation encounters included.
*/
define fluent function observationVisit(encounter FHIR.Encounter):
  Last(
    (encounter.includedEncounters()) IncludedEncounter
      where IncludedEncounter.type in CQMConcepts."Observation Services"
        and IncludedEncounter.status = 'finished'
  )

/*
@description: Returns the interval from the start of the first encounter to the end of the last encounter
in the hospitalization event
@comment: Expects an encounter returned from the "Hospitalization Encounters" function.
*/
define fluent function hospitalization(encounter FHIR.Encounter):
  encounter X
    let encounters: X.includedEncounters()
    return Interval[start of First(encounters).period, end of Last(encounters).period]

/*
@description: Returns the locations of every encounter in the hospitalization event
@comment: Expects an encounter returned from the "Hospitalization Encounters" function.
*/
define fluent function hospitalizationLocations(encounter FHIR.Encounter):
  flatten ((encounter.includedEncounters()) IE return all IE.location)

/*
@description: Returns the length of stay in days of the hospitalization event, from admission to discharge
@comment: Expects an encounter returned from the "Hospitalization Encounters" function.
*/
define fluent function hospitalizationLengthOfStay(encounter FHIR.Encounter):
  encounter.hospitalization().lengthInDays()

/*
@description: Returns the admission time of the hospitalization event
@comment: Expects an encounter returned from the "Hospitalization Encounters" function.
*/
define fluent function hospitalAdmissionTime(encounter FHIR.Encounter):
  start of encounter.hospitalization()

/*
@description: Returns the discharge time of the hospitalization event
*/
define fluent function hospitalDischargeTime(encounter FHIR.Encounter):
  end of encounter.period

/*
@description: Returns the condition recorded as the principal diagnosis of the given encounter
@comment: The principal diagnosis is the encounter diagnosis with a use of billing and a rank of 1. Note that
the diagnosis element of Encounter is not populated in every implementation; consider the other sources
of evidence of a diagnosis during an encounter (encounter diagnoses, problem list items overlapping the
encounter, and the encounter's reasonCode) where measure intent allows.
*/
define fluent function principalDiagnosis(encounter FHIR.Encounter):
  First(
    (encounter.diagnosis D
      where D.use ~ FHIRCommon."Billing"
        and D.rank = 1
    ) PrincipalDiagnosis
      return singleton from (
        [FHIR.Condition] C
          where PrincipalDiagnosis.condition.references(C)
      )
  )
