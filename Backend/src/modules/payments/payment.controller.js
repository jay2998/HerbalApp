import { PaymentService } from "./payment.service.js";
import { sendSuccess } from "../../utils/response.js";

export class PaymentController {
  static async getAccounts(req, res, next) {
    try {
      const data = PaymentService.getAccounts();
      return sendSuccess(res, data);
    } catch (err) { next(err); }
  }

  static async payJazzCash(req, res) {
    try {
      const result = await PaymentService.payWithJazzCash(req.params.orderId, req.body.payment_token, {
        mobile: req.body.mobile,
        cnic: req.body.cnic,
      });
      return sendSuccess(res, result);
    } catch (err) {
      res.status(err.status || 500).json({ success: false, message: err.status ? err.message : "Payment could not be started" });
    }
  }

  static async jazzCashStatus(req, res) {
    try {
      const result = await PaymentService.jazzCashStatus(req.params.orderId, req.query.token);
      return sendSuccess(res, result);
    } catch (err) {
      res.status(err.status || 500).json({ success: false, message: err.status ? err.message : "Could not check payment status" });
    }
  }

  static async startSafepay(req, res) {
    try {
      const result = await PaymentService.startSafepay(req.params.orderId, req.body.payment_token);
      return sendSuccess(res, result);
    } catch (err) {
      if (!err.status) console.error("[safepay] start failed:", err.message);
      res.status(err.status || 502).json({ success: false, message: err.status ? err.message : "Couldn't reach the payment gateway. Please try again." });
    }
  }

  static async safepayStatus(req, res) {
    try {
      const result = await PaymentService.safepayStatus(req.params.orderId, req.query.token, req.query.tracker);
      return sendSuccess(res, result);
    } catch (err) {
      res.status(err.status || 500).json({ success: false, message: err.status ? err.message : "Could not check payment status" });
    }
  }

  // Answers SafePay quickly; anything but a bad signature is a 200 so a
  // transient hiccup on our side is caught by the return page / next poll
  // rather than a pile of retries.
  static async safepayWebhook(req, res) {
    try {
      await PaymentService.handleSafepayWebhook(req.body, req.get("X-SFPY-SIGNATURE"));
      res.status(200).json({ success: true });
    } catch (err) {
      if (err.status === 401) return res.status(401).json({ success: false });
      console.error("[safepay] webhook failed:", err.message);
      res.status(200).json({ success: true });
    }
  }

  static async demoApproveMpin(req, res) {
    try {
      const result = await PaymentService.demoApproveMpin(req.params.orderId, req.body.payment_token, {
        mpin: req.body.mpin,
        decline: Boolean(req.body.decline),
      });
      return sendSuccess(res, result);
    } catch (err) {
      res.status(err.status || 500).json({ success: false, message: err.status ? err.message : "Could not approve payment" });
    }
  }

  static async adminVerify(req, res, next) {
    try {
      const result = await PaymentService.adminVerify(req.params.id, !!req.body.approve, req.user?.id);
      return sendSuccess(res, result);
    } catch (err) {
      res.status(err.status || 500).json({ success: false, message: err.message });
    }
  }

  static async adminList(req, res, next) {
    try {
      const data = await PaymentService.adminList();
      return sendSuccess(res, data);
    } catch (err) { next(err); }
  }
}
