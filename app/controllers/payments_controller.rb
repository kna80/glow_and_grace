class PaymentsController < ApplicationController
  before_action :load_order

  def create
    if @order.payment_status == "paid"
      redirect_to order_confirmation_path(@order), notice: "Order already paid."
      return
    end

    if @order.stripe_session_id.present?
      existing = Stripe::Checkout::Session.retrieve(@order.stripe_session_id)

      if existing.payment_status == "paid"
        redirect_to payment_success_path(@order)
        return
      elsif existing.status == "open"
        redirect_to existing.url, allow_other_host: true
        return
      elsif existing.status != "expired"
        redirect_to order_confirmation_path(@order), alert: "Payment is being processed."
        return
      end
    end

    checkout_session = Stripe::Checkout::Session.create(
      {
        allowed_payment_method_types: [ "card" ],
        mode: "payment",
        customer_email: @order.email,
        client_reference_id: @order.id.to_s,
        line_items: [
          {
            price_data: {
              currency: "cad",
              product_data: {
                name: "Glow & Grace Order ##{@order.id}"
              },
              unit_amount: (@order.total * 100).round.to_i
            },
            quantity: 1
          }
        ],
        success_url: payment_success_url(@order),
        cancel_url: payment_cancel_url(@order)
      },
      {
        idempotency_key: "checkout-v2-order-#{@order.id}-#{@order.stripe_session_id || 'initial'}"
      }
    )

    @order.update!(stripe_session_id: checkout_session.id)

    redirect_to checkout_session.url, allow_other_host: true
  rescue Stripe::StripeError => e
    Rails.logger.error("Stripe error: #{e.class}: #{e.message}")
    redirect_to order_confirmation_path(@order),
                alert: "Unable to start payment. Please try again."
  end

  def success
    if @order.stripe_session_id.blank?
      redirect_to order_confirmation_path(@order), alert: "Payment not found."
      return
    end

    checkout_session = Stripe::Checkout::Session.retrieve(
      @order.stripe_session_id
    )

    if checkout_session.payment_status == "paid" &&
       checkout_session.client_reference_id == @order.id.to_s &&
       checkout_session.amount_total == (@order.total * 100).round.to_i &&
       checkout_session.currency == "cad" &&
       checkout_session.livemode == false

      @order.with_lock do
        unless @order.payment_status == "paid"
          @order.update!(
            payment_status: "paid",
            status: "processing"
          )
        end
      end

      redirect_to order_confirmation_path(@order),
                  notice: "Payment successful!"
    else
      redirect_to order_confirmation_path(@order),
                  alert: "Payment has not been confirmed."
    end
  rescue Stripe::StripeError => e
    Rails.logger.error("Stripe error: #{e.class}: #{e.message}")
    redirect_to order_confirmation_path(@order),
                alert: "Unable to verify payment."
  end

  def cancel
    redirect_to order_confirmation_path(@order),
                alert: "Payment cancelled. You can try again."
  end

  private

  def load_order
    @order = Order.find(params[:id])

    unless session[:last_order_id].to_i == @order.id
      raise ActiveRecord::RecordNotFound
    end
  end
end
