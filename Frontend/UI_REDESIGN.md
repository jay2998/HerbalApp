Medishop UI refresh
===================

The storefront and admin use a teal, mint and white pharmacy theme based on `herbel.webp`. The shared brand assets are `src/assets/medishop.svg` and `src/assets/medishop-mark.svg`.

Medicine and herbal photography is configured as external URLs in `src/utils/medishop.js`. Known stock perfume photos from the old theme are substituted at display time, including thumbnails in the admin, cart and orders. Uploaded photos, catalog names, IDs, slugs, prices, stock and submitted payloads are retained.

Legacy CMS marketing copy is adapted for display. Raw CMS records, field names, section IDs, save operations and API clients remain unchanged. Custom uploaded video still appears in the care banner. Backend files have not been edited.

Image sources include:

- [Herbal tincture by Sia Ray](https://unsplash.com/photos/RnunBYTK4y8)
- [Digital thermometer by Bianca Ackermann](https://unsplash.com/photos/DyGqJk-B-xE)
- [Glucose meter by Jane Korsak](https://unsplash.com/photos/BlgBBf_b_94)
- [Dropper bottle by Elsa Olofsson](https://unsplash.com/photos/xybamWLVDMI)
- [Medicine bottle photography](https://unsplash.com/s/photos/medicine-bottle)

Screenshots in `ui-preview/` use an isolated sample medicine catalog for visual review. They do not represent changes to the live catalog or backend.
