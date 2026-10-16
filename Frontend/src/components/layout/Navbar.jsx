import { ShoppingBag, Heart, Search, User, Menu, X, Leaf, ArrowUpRight } from "lucide-react";
import { useCallback, useEffect, useState } from "react";
import { Link, useLocation, useNavigate } from "react-router-dom";
import { useDispatch, useSelector } from "react-redux";
import { openLogin, closeAuth, openCart, closeCart, openSearch, closeSearch } from "../../store/slice/Uislice";
import AuthModal from "../auth/AuthModal";
import CartSidebar from "../cart/CartSidebar";
import SearchModal from "../searchModal";
import logo from "../../assets/medishop.svg";

const links = [{ name: "Home", path: "/" }, { name: "Shop", path: "/shops" }, { name: "About us", path: "/about" }, { name: "Contact", path: "/contact" }];
const Navbar = () => {
  const location = useLocation();
  const navigate = useNavigate();
  const dispatch = useDispatch();
  const { authModal, isCartOpen, isSearchOpen } = useSelector(state => state.ui);
  const isAuthenticated = useSelector(state => state.auth.isAuthenticated);
  const cartCount = useSelector(state => (state.cart?.items || []).reduce((sum, item) => sum + item.quantity, 0));
  const wishlistCount = useSelector(state => state.wishlist?.items?.length || 0);
  const [mobileOpen, setMobileOpen] = useState(false);
  const closeCartDrawer = useCallback(() => dispatch(closeCart()), [dispatch]);
  const closeSearchModal = useCallback(() => dispatch(closeSearch()), [dispatch]);
  useEffect(() => {
    if (!mobileOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const onKey = event => { if (event.key === "Escape") setMobileOpen(false); };
    window.addEventListener("keydown", onKey);
    return () => { document.body.style.overflow = previous; window.removeEventListener("keydown", onKey); };
  }, [mobileOpen]);
  const account = () => isAuthenticated ? navigate("/dashboard") : dispatch(openLogin());
  const active = path => location.pathname === path || (path === "/shops" && location.pathname.startsWith("/shop/"));
  return <>
    <header className="medicine-header">
      <div className="medicine-announcement page-x"><div className="page-inner"><span><Leaf size={13} />Your everyday herbal & health essentials</span><Link to="/shops">Discover the collection<ArrowUpRight size={13} /></Link></div></div>
      <nav className="page-x medicine-nav" aria-label="Main navigation"><div className="page-inner">
        <Link to="/" aria-label="Medishop home"><img src={logo} alt="Medishop" className="medicine-logo" /></Link>
        <div className="medicine-desktop-links">{links.map(link => <Link key={link.path} to={link.path} aria-current={active(link.path) ? "page" : undefined} className={active(link.path) ? "is-active" : ""}>{link.name}</Link>)}</div>
        <div className="medicine-nav-actions">
          <button onClick={() => dispatch(openSearch())} aria-label="Search products"><Search size={19} /></button>
          <button onClick={account} aria-label="My account"><User size={19} /></button>
          <Link to="/wishlist" aria-label={"Wishlist" + (wishlistCount ? ", " + wishlistCount + " items" : "")}><Heart size={19} />{wishlistCount > 0 && <span className="nav-count">{wishlistCount}</span>}</Link>
          <button className="medicine-bag" onClick={() => dispatch(openCart())} aria-label={"Open cart" + (cartCount ? ", " + cartCount + " items" : "")}><ShoppingBag size={19} />{cartCount > 0 && <span className="nav-count">{cartCount}</span>}</button>
          <button className="medicine-menu-toggle" onClick={() => setMobileOpen(value => !value)} aria-label={mobileOpen ? "Close menu" : "Open menu"} aria-expanded={mobileOpen} aria-controls="medicine-mobile-menu">{mobileOpen ? <X size={21} /> : <Menu size={21} />}</button>
        </div>
      </div></nav>
    </header>
    {mobileOpen && <div className="medicine-mobile-overlay" onClick={() => setMobileOpen(false)}><nav id="medicine-mobile-menu" className="medicine-mobile-menu" aria-label="Mobile navigation" onClick={event => event.stopPropagation()}><div className="flex items-center justify-between"><img src={logo} alt="Medishop" className="medicine-logo" /><button aria-label="Close menu" onClick={() => setMobileOpen(false)}><X /></button></div>{links.map(link => <Link key={link.path} to={link.path} onClick={() => setMobileOpen(false)} aria-current={active(link.path) ? "page" : undefined}>{link.name}<ArrowUpRight size={18} /></Link>)}<Link to="/wishlist" onClick={() => setMobileOpen(false)}>My wishlist<Heart size={18} /></Link><p>Herbal wellness. Everyday care.</p></nav></div>}
    <AuthModal view={authModal} onClose={() => dispatch(closeAuth())} />
    <CartSidebar isOpen={isCartOpen} onClose={closeCartDrawer} />
    <SearchModal isOpen={isSearchOpen} onClose={closeSearchModal} />
  </>;
};
export default Navbar;
