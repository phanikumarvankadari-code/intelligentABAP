@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'Material Stock by Plant & Storage Location'
@ObjectModel.usageType: {
  serviceType: #ODATA,
  sizeCategory: #L
}
define view ZI_MAT_STOCK
  as select from mara
    inner join marc   on mara.matnr = marc.matnr
    inner join mard   on marc.matnr = mard.matnr
                      and marc.werks = mard.werks
    inner join makt   on mara.matnr = makt.matnr
    left outer join mbew on mara.matnr = mbew.matnr
{
  key mara.matnr,
  key marc.werks,
  key mard.lgort,
  
  mara.mtart,
  mara.meins,
  makt.maktx,
  
  marc.pstat,
  marc.dismm,
  
  mard.labst,
  mard.umlmc,
  mard.einme,
  mard.aedat,
  mard.aendu,
  
  mbew.verpr,
  cast( mard.labst * mbew.verpr as dec( 15, 2 ) ) as stock_value
}
where
  mara.lvorm = ' '
  and marc.lvorm = ' '
  and marc.pstat in ( 'AX' )
  and marc.dismm in ( 'S', 'V' );
