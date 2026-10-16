import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "./index.css";
import "./medishop.css";
import App from "./App.jsx";
import { Provider } from "react-redux";
import { store } from "./store/index.js";
import { initPixel } from "./lib/metaPixel.js";

initPixel();

createRoot(document.getElementById("root")).render(
  <StrictMode>
    <Provider store={store}>
      <App />
    </Provider>
  </StrictMode>,
);
