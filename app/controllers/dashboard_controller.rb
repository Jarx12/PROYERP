class DashboardController < ApplicationController
  def index
    # Contadores para el Dashboard
    @total_employees = Employee.count
    @total_documents = Document.visible_to(current_user).count
    @total_products = Product.count
    @bank_accounts = BankAccount.all
    @total_ves_balance = BankAccount.where(currency: "VES").sum(:balance)
    @total_usd_balance = BankAccount.where(currency: "USD").sum(:balance)
    @total_vehicles = Vehicle.count
    @unread_contact_messages = ContactMessage.unread.count
    @total_contact_messages = ContactMessage.count
    # @low_stock_products = Product.where("stock_current <= stock_minimum").count
  end
end
