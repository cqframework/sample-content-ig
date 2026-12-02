/*
EXAMPLE ONLY: This library is an example for illustrating content IG development. It is not intended
for use as production logic.

For guidance on writing quality improvement logic with CQL, refer to the Using CQL With FHIR IG
(https://hl7.org/fhir/uv/cql/), and for quality measures specifically, the CMS Quality Measure
Development IG (https://build.fhir.org/ig/cqframework/cms-qmd/).
*/
/*
@description: Supplemental data elements for use with clinical quality measures
@comment: Written against base FHIR R4 so that it can be used in any jurisdiction. Race and ethnicity are
not included, because their representation (such as the US Core race and ethnicity extensions) is
jurisdiction-specific. A jurisdiction-specific content IG can add them in its own supplemental data library.

@update: BTR 2020-03-31 -> Incremented version to 2.0.0
@update: BTR 2022-05-26 -> Updated FHIR version to 4.0.1, AU 2022 content
@update: JSR 2023-07-18 -> Updated "Payer" value set name to "Payer Type"
@update: 2026-12-01 -> Refactored from QICore to base FHIR; removed the US-specific race and ethnicity elements
*/
library SupplementalDataElementsExample version '0.5.7-cibuild'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include hl7.fhir.uv.cql.FHIRCommon version '2.0.0' called FHIRCommon

codesystem "AdministrativeGender": 'http://terminology.hl7.org/CodeSystem/v3-AdministrativeGender'

valueset "Payer Type": 'http://somewhere.org/fhir/uv/mycontentig/ValueSet/payer-type'

code "Male": 'M' from "AdministrativeGender" display 'Male'
code "Female": 'F' from "AdministrativeGender" display 'Female'

context Patient

define "SDE Payer":
  [FHIR.Coverage: type in "Payer Type"] Payer
    return {
      code: Payer.type,
      period: Payer.period
    }

define "SDE Sex":
  case
    when Patient.gender = 'male' then "Male"
    when Patient.gender = 'female' then "Female"
    else null
  end
