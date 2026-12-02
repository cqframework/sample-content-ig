/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library RetrieveExample version '0.5.7-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

codesystem "LOINC": 'http://loinc.org'

valueset "Lung Cancer":  'http://somewhere.org/fhir/uv/mycontentig/ValueSet/lung-cancer'
valueset "Active Condition Clinical Status": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/active-condition-clinical-status'

code "Tobacco Smoking Status": '72166-2' from "LOINC"

context Patient

define "Smoking status observation":
  [Observation: "Tobacco Smoking Status"] O
    where O.status in { 'final', 'amended' }

define "Lung cancer diagnosis":
  [Condition: "Lung Cancer"] C
    where C.clinicalStatus in "Active Condition Clinical Status"
