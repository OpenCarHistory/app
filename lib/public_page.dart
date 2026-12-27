// Destinations fixes relues avec le code. Aucune saisie dans l’URL.
enum PublicPage {
  ademe(
    'Notice ADEME',
    'https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france',
  ),
  rappelConso('RappelConso', 'https://rappel.conso.gouv.fr/'),
  safetyGate('Safety Gate', 'https://ec.europa.eu/safety-gate/screen/home'),
  sourceCode('Code source sur GitHub', 'https://github.com/OpenCarHistory/app');

  const PublicPage(this.label, this.url);
  final String label;
  final String url;
}
