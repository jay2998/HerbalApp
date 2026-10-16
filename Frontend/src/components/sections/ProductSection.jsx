import { presentMarketing } from "../../utils/medishop";
import { LuSparkles } from "react-icons/lu";
import { useMemo } from "react";
import SampleProduct from "../SampleProduct";
import SectionHeader from "../SectionHeader";
import { useSelector } from "react-redux";


const ProductSection = () => {
  const products = useSelector((state) => state.products?.items);
  const { loading, error } = useSelector((state) => state.products);
  const sectionState = useSelector((state) => state.site.sections.find(s => s.id === "new-arrivals"));
  
  const content = presentMarketing(sectionState?.content || {});

  const visibleProducts = useMemo(() => {
    const allProducts = products || [];
    const slugs = content?.product_slugs;
    if (slugs && typeof slugs === 'string') {
      const slugArray = slugs.split(",").map(s => s.trim()).filter(Boolean);
      return slugArray.map(slug => allProducts.find(p => p.slug === slug)).filter(Boolean);
    }
    return allProducts.slice(0, 8);
  }, [products, content]);

  return (
    <section className="page-section bg-white medicine-products">
      <div className="page-inner flex flex-col gap-8 sm:gap-10">
        <SectionHeader
          badge={content.badge || "New Arrivals"}
          icon={<LuSparkles size={13} />}
          heading={content.heading || "Featured Products"}
          subtext={content.subtext}
          ctaLabel={content.ctaLabel || "Shop Now"}
          ctaLink={content.ctaLink || "/shops"}
        />

        {!loading && visibleProducts.length === 0 && <p role="status" className="rounded border border-black/10 bg-[#f7fbfa] px-5 py-6 text-sm text-black/60">{error ? "Products are temporarily unavailable. Please try again shortly." : "New essentials will appear here as they are added to the shop."}</p>}
        <div className="grid grid-cols-2 gap-x-4 gap-y-8 sm:gap-x-6 lg:grid-cols-4" aria-busy={loading}>
          {loading && !visibleProducts.length && Array.from({ length: 8 }, (_, index) => <div key={index} className="aspect-[3/4] animate-pulse rounded bg-[#edf7f3]" aria-hidden="true" />)}
          {visibleProducts.map((product, index) => (
            <SampleProduct key={product.id || index} {...product} />
          ))}
        </div>
      </div>
    </section>
  );
};

export default ProductSection;
