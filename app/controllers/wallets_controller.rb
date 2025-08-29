class WalletsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user_wallet, only: [:deposit, :withdraw, :transfer, :balance, :transactions]

  def index
    @wallets = [current_user.wallet]
    render json: @wallets.map { |w| wallet_json(w) }
  end

  def show
    wallet = Wallet.find(params[:id])
    render json: wallet_json(wallet)
  end

  def deposit
    begin
      metadata = params[:metadata] || {}
      transaction = WalletService.deposit(@wallet, params[:amount].to_f, metadata)
      
      render json: {
        message: 'Deposit successful',
        transaction: transaction_json(transaction),
        wallet: wallet_json(@wallet.reload)
      }, status: :ok
    rescue WalletService::InvalidAmountError => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue => e
      render json: { error: e.message }, status: :unprocessable_entity
    end
  end

  def withdraw
    begin
      metadata = params[:metadata] || {}
      transaction = WalletService.withdraw(@wallet, params[:amount].to_f, metadata)
      
      render json: {
        message: 'Withdrawal successful',
        transaction: transaction_json(transaction),
        wallet: wallet_json(@wallet.reload)
      }, status: :ok
    rescue WalletService::InsufficientFundsError => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue WalletService::InvalidAmountError => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue => e
      render json: { error: e.message }, status: :unprocessable_entity
    end
  end

  def transfer
    begin
      target_wallet = Wallet.find(params[:target_wallet_id])
      metadata = params[:metadata] || {}
      transaction = WalletService.transfer(@wallet, target_wallet, params[:amount].to_f, metadata)
      
      render json: {
        message: 'Transfer successful',
        transaction: transaction_json(transaction),
        source_wallet: wallet_json(@wallet.reload),
        target_wallet: wallet_json(target_wallet.reload)
      }, status: :ok
    rescue ActiveRecord::RecordNotFound => e
      render json: { error: 'Target wallet not found' }, status: :unprocessable_entity
    rescue WalletService::InvalidAmountError, 
           WalletService::InsufficientFundsError => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue => e
      render json: { error: e.message }, status: :unprocessable_entity
    end
  end

  def balance
    render json: { balance: @wallet.balance.to_f }
  end

  def transactions
    transactions = Transaction.includes(:source_wallet, :target_wallet)
                             .where('source_wallet_id = ? OR target_wallet_id = ?', @wallet.id, @wallet.id)
                             .order(created_at: :desc)
    
    render json: {
      transactions: transactions.map { |t| transaction_json(t) },
      total_count: transactions.count
    }
  end

  private

  def set_wallet
    @wallet = Wallet.find(params[:id])
  end

  def set_user_wallet
    @wallet = current_user.wallet
  end

  def deposit_params
    params.permit(:amount, metadata: {})
  end

  def withdraw_params
    params.permit(:amount, metadata: {})
  end

  def transfer_params
    params.permit(:amount, :target_wallet_id, metadata: {})
  end

  def wallet_json(wallet)
    {
      id: wallet.id,
      balance: wallet.balance,
      calculated_balance: wallet.calculated_balance,
      owner_type: wallet.owner_type,
      owner_id: wallet.owner_id,
      owner_name: wallet.owner.respond_to?(:name) ? wallet.owner.name : "#{wallet.owner_type} ##{wallet.owner_id}",
      created_at: wallet.created_at,
      updated_at: wallet.updated_at
    }
  end

  def transaction_json(transaction)
    result = {
      id: transaction.id,
      type: transaction.type,
      amount: transaction.amount,
      source_wallet_id: transaction.source_wallet_id,
      target_wallet_id: transaction.target_wallet_id,
      metadata: transaction.metadata,
      created_at: transaction.created_at
    }
    
    # Add source wallet owner info if present
    if transaction.source_wallet
      result[:source_wallet_owner] = {
        type: transaction.source_wallet.owner_type,
        id: transaction.source_wallet.owner_id,
        name: transaction.source_wallet.owner.respond_to?(:name) ? transaction.source_wallet.owner.name : "#{transaction.source_wallet.owner_type} ##{transaction.source_wallet.owner_id}"
      }
    end
    
    # Add target wallet owner info if present
    if transaction.target_wallet
      result[:target_wallet_owner] = {
        type: transaction.target_wallet.owner_type,
        id: transaction.target_wallet.owner_id,
        name: transaction.target_wallet.owner.respond_to?(:name) ? transaction.target_wallet.owner.name : "#{transaction.target_wallet.owner_type} ##{transaction.target_wallet.owner_id}"
      }
    end
    
    result
  end
end