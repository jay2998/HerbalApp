import { useState } from "react";
import { useSelector } from "react-redux";
import { Link } from "react-router-dom";
import { ArrowRight, Leaf, Pill, Thermometer, HandHeart, ShieldCheck, Stethoscope, Truck, Headphones, Heart, Quote, ChevronLeft, ChevronRight, Star } from "lucide-react";
import { medicineImages, presentMarketing, marketingImage, medicineCopy } from "../../utils/medishop";
import { resolveImg } from "../../utils/resolveImg";
import { subscribeNewsletterRequest } from "../../api/newsletterApi";

const CATEGORY_DEFAULTS = [
  { name: "Herbal Care", Icon: Leaf, image: medicineImages.herbs },
  { name: "Medicine", Icon: Pill, image: medicineImages.medicine },
  { name: "Vitamins", Icon: Heart, image: medicineImages.supplements },
  { name: "Personal Care", Icon: HandHeart, image: medicineImages.care },
  { name: "Health Devices", Icon: Thermometer, image: "https://images.unsplash.com/photo-1714642596931-2293df25c4a3?auto=format&fit=crop&w=400&q=85" },
  { name: "Protection", Icon: ShieldCheck, image: medicineImages.masks },
];

export function PharmacyCategories() {
  const products = useSelector(state => state.products.items) || [];
  const names = [...new Set(products.map(product => product.category_name || product.category).filter(name => typeof name === "string" && name))].slice(0, 6);
  const categories = names.length ? names.map((name, index) => ({ ...CATEGORY_DEFAULTS[index], name, actual: true })) : CATEGORY_DEFAULTS;
  return <section className="page-section medicine-categories"><div className="page-inner"><div className="medicine-centered-title"><p className="medicine-eyebrow">A little something for every routine</p><h2>Top Categories</h2></div><div className="medicine-category-grid">{categories.map(({ name, Icon, image, actual }) => <Link key={name} to={actual ? `/shops?category=${encodeURIComponent(name)}` : "/shops"} className="medicine-category"><span className="category-picture"><img src={image} alt="" loading="lazy" /><Icon size={19} /></span><strong>{name}</strong><small>{actual ? `${products.filter(product => (product.category_name || product.category) === name).length} items` : "Explore essentials"}</small></Link>)}</div></div></section>;
}

export function PharmacyNewsletter() {
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState("idle");
  const [message, setMessage] = useState("");
  const subscribe = async event => {
    event.preventDefault();
    if (status === "loading") return;
    setStatus("loading"); setMessage("");
    try {
      const response = await subscribeNewsletterRequest(email.trim());
      setStatus("success"); setEmail(""); setMessage(response.data?.message || "You're on the list. Thank you!");
    } catch (error) { setStatus("error"); setMessage(error.response?.data?.message || "We couldn't subscribe you. Please try again."); }
  };
  return <section className="medicine-newsletter page-x"><div className="page-inner"><div><p className="medicine-eyebrow">Good things, in your inbox</p><h2>Fresh arrivals. <span>A little extra care.</span></h2><p>Subscribe for wellness essentials, new arrivals and store offers.</p></div><form onSubmit={subscribe}><div><label htmlFor="home-newsletter" className="sr-only">Email address</label><input id="home-newsletter" type="email" required placeholder="Enter your email address" value={email} onChange={event => setEmail(event.target.value)} /><button type="submit" disabled={status === "loading"}>{status === "loading" ? "Joining..." : "Subscribe"}<ArrowRight size={16} /></button></div>{message && <p role={status === "error" ? "alert" : "status"}>{message}</p>}</form></div></section>;
}

export function PharmacyOffers() {
  const raw = useSelector(state => state.site.sections.find(section => section.id === "collections")?.content) || {};
  const content = presentMarketing(raw);
  const cards = content.cards?.length ? content.cards : [
    { title1: "Nature's goodness.", title2: "Everyday wellness.", wearType: "HERBAL ESSENTIALS", images: medicineImages.herbs, link: "/shops" },
    { title1: "Little essentials.", title2: "Better routines.", wearType: "PERSONAL CARE", images: medicineImages.masks, link: "/shops" },
  ];
  return <section className="page-section medicine-offers"><div className="page-inner medicine-offer-grid">{cards.map((card, index) => {
    const source = Array.isArray(card.images) ? card.images[0] : String(card.images || "").split(",")[0];
    return <article className="medicine-offer" key={card.id || index}><div><p className="medicine-eyebrow">{card.wearType || "EVERYDAY CARE"}</p><h2>{card.title1 || "Care for yourself."}<br />{card.title2 || "Naturally."}</h2>{card.description && <p>{card.description}</p>}<Link to={card.link || "/shops"} className="medicine-button">Shop now<ArrowRight size={14} /></Link></div><img src={marketingImage(resolveImg(source), index % 2 ? medicineImages.masks : medicineImages.herbs)} alt="Herbal and health care essentials" loading="lazy" /></article>;
  })}</div></section>;
}

export function PharmacyCareBanner() {
  const raw = useSelector(state => state.site.sections.find(section => section.id === "brand-film")?.content) || {};
  const content = presentMarketing(raw);
  return <section className="medicine-care-banner page-x"><div className="page-inner"><div><p className="medicine-eyebrow"><Leaf size={15} />Wellness starts with the everyday</p><h2>{content.heading || "A little care goes a long way."}</h2><p>{content.subtext || "Make room for a healthier routine. Explore herbal wellness and personal care essentials, thoughtfully selected for you."}</p><div className="care-banner-benefits"><span><Leaf size={19} />Herbal wellness</span><span><HandHeart size={19} />Personal care</span><span><Stethoscope size={19} />Health essentials</span></div><div className="flex flex-wrap items-center gap-5"><Link to={content.primaryLink || "/shops"} className="medicine-button">{content.primaryLabel || "Explore the shop"}<ArrowRight size={15} /></Link>{content.secondaryLabel && <Link to={content.secondaryLink || "/contact"} className="medicine-text-link">{content.secondaryLabel}<ArrowRight size={15} /></Link>}</div></div><div className="care-banner-media">{content.video_url ? <video src={resolveImg(content.video_url)} controls playsInline preload="metadata" poster={medicineImages.pharmacy} /> : <img src={medicineImages.pharmacy} alt="Everyday essentials in a pharmacy" loading="lazy" />}</div></div></section>;
}

export function PharmacyReviews() {
  const raw = useSelector(state => state.site.sections.find(section => section.id === "reviews")?.content) || {};
  const [position, setPosition] = useState(0);
  const reviews = Array.isArray(raw.reviews) ? raw.reviews : [];
  const visible = Array.from({ length: Math.min(3, reviews.length) }, (_, index) => reviews[(position + index) % reviews.length]);
  return <section className="page-section medicine-reviews"><div className="page-inner"><div className="medicine-section-heading"><div><p className="medicine-eyebrow">{medicineCopy(raw.badge || "Our community")}</p><h2>{medicineCopy(raw.heading || "What Our Customers Say")}</h2></div>{reviews.length > 3 && <div className="review-arrows"><button aria-label="Previous reviews" onClick={() => setPosition(value => (value - 1 + reviews.length) % reviews.length)}><ChevronLeft size={18} /></button><button aria-label="Next reviews" onClick={() => setPosition(value => (value + 1) % reviews.length)}><ChevronRight size={18} /></button></div>}</div>{reviews.length ? <div className="medicine-review-grid">{visible.map((review, index) => <article key={`${review.name}-${index}`}><div className="review-stars" aria-label={`${review.rating || 5} out of 5 stars`}>{Array.from({ length: 5 }, (_, star) => <Star key={star} size={14} fill={star < Number(review.rating || 5) ? "currentColor" : "none"} />)}</div><p>{review.text || review.content}</p><div className="review-person"><div>{review.avatar && <img src={resolveImg(review.avatar)} alt="" loading="lazy" />}<span><strong>{review.name}</strong><small>{review.role || "Customer"}</small></span></div><Quote size={23} /></div></article>)}</div> : <div className="medicine-review-empty"><Quote size={30} /><div><h3>Your experience matters.</h3><p>Purchased from Medishop? Share a review on your product page.</p></div><Link to="/shops" className="medicine-text-link">Explore products<ArrowRight size={16} /></Link></div>}</div></section>;
}

export function PharmacyServiceStrip() {
  const services = [{ Icon: Truck, title: "Delivery with care", text: "Shop from the comfort of home" }, { Icon: Leaf, title: "Everyday wellness", text: "Essentials for your daily routine" }, { Icon: Headphones, title: "Friendly support", text: "We're here when you need us" }, { Icon: ShieldCheck, title: "Secure checkout", text: "Simple, protected payments" }];
  return <section className="medicine-services page-x"><div className="page-inner">{services.map(({ Icon, title, text }) => <div key={title}><Icon size={30} strokeWidth={1.3} /><div><h3>{title}</h3><p>{text}</p></div></div>)}</div></section>;
}
