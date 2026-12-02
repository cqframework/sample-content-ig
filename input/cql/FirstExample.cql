/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
library FirstExample version '0.5.7-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

valueset "Marital Status": 'http://hl7.org/fhir/ValueSet/marital-status'

context Patient

define PatientExample:
  Patient P
    where P.gender = 'male'
      and P.active is true
      and P.birthDate 30 years or more before Today()
      and not(P.deceased)
      and P.maritalStatus in "Marital Status"
