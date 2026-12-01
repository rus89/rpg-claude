# GeoAgro Srbija

Explore registered agricultural holdings across Serbian municipalities. GeoAgro is a Serbian-language app for people comparing local farm numbers, farm sizes and the age structure of farm operators.

[Get GeoAgro on Google Play](https://play.google.com/store/apps/details?id=com.serbiaOpenData.rpg_claude) · [App family page](https://rus89.github.io/serbia-open-data-website/#geoagro)

**How has the number of active farms in my municipality changed?** Find the municipality in **Opštine**, open its details and compare the available dated snapshots.

## Explore the data

- **Pregled** shows national totals, municipality rankings, farm sizes and operator age groups.
- **Opštine** lets you search municipalities and inspect their breakdowns and trends.
- **Trendovi** compares snapshots with dataset, municipality and category filters.
- **Mapa** colors municipalities by active farm count, average farm size, estimated average operator age or the share of operators under 40.

Each data screen has help. **O aplikaciji** provides source links, feedback and introduction replay, including when data cannot load. Report bugs or suggest improvements through [GitHub Issues](https://github.com/rus89/rpg-claude/issues).

## Sources and limits

The Administration for Agrarian Payments publishes the three datasets on Serbia’s open data portal.

| Dataset | What it contains |
|---|---|
| [Farm registry](https://data.gov.rs/sr/datasets/rpg-broj-svikh-registrovanikh-poljoprivrednikh-gazdinstava-aktivna-gazdinstva/) | Registered and active holdings by municipality and organizational form |
| [Farm size](https://data.gov.rs/sr/datasets/velichina-pg-poljoprivrednikh-gazdinstava-u-republitsi-srbiji/) | Holding counts and land area by size bracket |
| [Operator age](https://data.gov.rs/sr/datasets/rpg-broj-nosiotsa-aktivnikh-gazdinstava-prema-starosnoj-strukturi/) | Active farm operator counts by age bracket |

Registry snapshots go back to 2018. Each records a point in time. See the configured snapshot lists for the [registry](lib/data/data_source.dart), [farm sizes](lib/data/farm_size_source.dart) and [operator ages](lib/data/age_source.dart). The app downloads the configured CSV files at runtime and keeps parsed data for the session. An internet connection is needed to load the data and map tiles. Municipality boundaries are bundled GeoJSON from GADM, with OpenStreetMap base tiles.

Check the date shown for each dataset. Failed downloads are skipped, so the newest available snapshot can differ between datasets or sessions. Municipality names need normalization across CSVs and boundaries. A zero on the map can mean missing data. Average operator age is estimated from age brackets.

GeoAgro is an independent project and is not affiliated with or endorsed by a Serbian government body. The Play release may differ from this checkout.

## Run locally

Use Flutter **3.41.3**, the version pinned in [CI](.github/workflows/flutter.yml), with Dart 3.11. No API keys or environment files are required.

```sh
git clone https://github.com/rus89/rpg-claude.git
cd rpg-claude
flutter pub get
flutter run
```

Choose a configured Flutter device when prompted. Generated providers are committed. After changing provider definitions, regenerate them with `dart run build_runner build`.

```sh
flutter analyze
flutter test
```

See [AGENTS.md](AGENTS.md) for development conventions and required Git hook setup, and the [Android release checklist](docs/play_store.md) for signing and Google Play publication.

## Architecture

Riverpod providers fetch and parse the three CSV datasets in parallel. GoRouter opens the dashboard when the primary registry dataset is ready. Farm-size and age data load independently. A name resolver matches inconsistent CSV municipality names to the GeoJSON boundaries.

| Path | Responsibility |
|---|---|
| [lib/data](lib/data) | Sources, CSV parsing, models and municipality name resolution |
| [lib/providers](lib/providers) | Async data and preference providers |
| [lib/screens](lib/screens) | Dashboard, municipality details, trends, map and About |
| [lib/navigation](lib/navigation) | GoRouter configuration and bottom navigation |
| [lib/layout](lib/layout) | Responsive layout |

See [pubspec.yaml](pubspec.yaml) for dependencies and [app family conventions](https://github.com/rus89/serbia-open-data-website#keeping-the-apps-in-sync) for shared publisher and help behavior.

[MIT license](LICENSE).
