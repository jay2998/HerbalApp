import { Outlet } from "react-router-dom";
import Navbar from "./Navbar";
import Footer from "./Footer";
import WhatsAppCTA from "./WhatsAppCTA";
import SmoothScroll from "./SmoothScroll";

const MainLayout = () => {
  return (
    <div className="medicine-storefront">
      <SmoothScroll />
      <Navbar />
      <main>
        <Outlet />
      </main>
      <Footer />
      <WhatsAppCTA />
    </div>
  );
};

export default MainLayout;
