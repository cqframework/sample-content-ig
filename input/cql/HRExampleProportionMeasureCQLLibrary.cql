/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library HRExampleProportionMeasureCQLLibrary version '0.5.8-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

include SupplementalDataElementsExample called SDE

codesystem "LOINC": 'http://loinc.org'

// A direct reference code whose display contains '<', which the narrative must escape
code "ISUP Grade (Grade Group) 1 (Gleason score <=6)": 'LA30794-4' from "LOINC" display 'ISUP Grade (Grade Group) 1 (Gleason score <=6)'

parameter "Measurement Period" Interval<DateTime>

context Patient

define "SDE Payer":
  SDE."SDE Payer"

define "SDE Sex":
  SDE."SDE Sex"

define "Initial Population":
  AgeInYearsAt(date from 
    end of "Measurement Period"
  ) in Interval[18, 75]

define "Denominator":
  "Initial Population"

define "Denominator Exclusions":
  exists ( [FHIR.Observation] GleasonGrade
      where GleasonGrade.value ~ "ISUP Grade (Grade Group) 1 (Gleason score <=6)"
  )

define "Numerator":
  "Initial Population"

define "Numerator Exclusion":
  "Initial Population"

define "Denominator Exception":
  "Initial Population"

define "Patient Age 18 Years or Older at Start of Measurement Period":
  AgeInYearsAt(date from start of "Measurement Period") >= 18

define "Patient Age Less than 18 Years Start of Measurement Period":
  AgeInYearsAt(date from start of "Measurement Period") < 18

define "RAV Patient Too Young at Start of Measurement Period":
  AgeInYearsAt(date from start of "Measurement Period") < 5

define "RAV Patient Too Old at Start of Measurement Period":
  AgeInYearsAt(date from start of "Measurement Period") > 80

define "Initial Population2":
  AgeInYearsAt(date from 
    end of "Measurement Period"
  ) in Interval[19, 76]

define "Denominator2":
  "Initial Population2"

define "Denominator Exclusions2":
  "Initial Population2"

define "Numerator2":
  "Initial Population2"

define "Numerator Exclusion2":
  "Initial Population2"

define "Denominator Exception2":
  "Initial Population2"