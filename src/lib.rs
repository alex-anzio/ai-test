use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::error::Error;
use std::fmt;

/// Custom error type for blockchain operations
#[derive(Debug)]
pub enum BlockchainError {
    ConnectionError(String),
    TransactionError(String),
    ValidationError(String),
    ParseError(String),
}

impl fmt::Display for BlockchainError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            BlockchainError::ConnectionError(msg) => write!(f, "Connection error: {}", msg),
            BlockchainError::TransactionError(msg) => write!(f, "Transaction error: {}", msg),
            BlockchainError::ValidationError(msg) => write!(f, "Validation error: {}", msg),
            BlockchainError::ParseError(msg) => write!(f, "Parse error: {}", msg),
        }
    }
}

impl Error for BlockchainError {}

/// Represents a blockchain transaction
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub hash: String,
    pub from: String,
    pub to: String,
    pub value: u64,
    pub gas_price: u64,
    pub gas_limit: u64,
    pub nonce: u64,
    pub data: Option<String>,
}

impl Transaction {
    /// Creates a new transaction
    pub fn new(
        from: String,
        to: String,
        value: u64,
        gas_price: u64,
        gas_limit: u64,
        nonce: u64,
    ) -> Self {
        Self {
            hash: String::new(),
            from,
            to,
            value,
            gas_price,
            gas_limit,
            nonce,
            data: None,
        }
    }

    /// Validates the transaction
    pub fn validate(&self) -> Result<(), BlockchainError> {
        if self.from.is_empty() {
            return Err(BlockchainError::ValidationError(
                "From address cannot be empty".to_string(),
            ));
        }

        if self.to.is_empty() {
            return Err(BlockchainError::ValidationError(
                "To address cannot be empty".to_string(),
            ));
        }

        if self.gas_limit == 0 {
            return Err(BlockchainError::ValidationError(
                "Gas limit must be greater than 0".to_string(),
            ));
        }

        Ok(())
    }

    /// Calculates transaction fee
    pub fn calculate_fee(&self) -> u64 {
        self.gas_price * self.gas_limit
    }
}

/// Represents a wallet with balance and transaction history
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Wallet {
    pub address: String,
    pub balance: u64,
    pub nonce: u64,
    pub transactions: Vec<Transaction>,
}

impl Wallet {
    /// Creates a new wallet
    pub fn new(address: String) -> Self {
        Self {
            address,
            balance: 0,
            nonce: 0,
            transactions: Vec::new(),
        }
    }

    /// Adds balance to the wallet
    pub fn add_balance(&mut self, amount: u64) {
        self.balance += amount;
    }

    /// Subtracts balance from the wallet
    pub fn subtract_balance(&mut self, amount: u64) -> Result<(), BlockchainError> {
        if self.balance < amount {
            return Err(BlockchainError::ValidationError(
                "Insufficient balance".to_string(),
            ));
        }
        self.balance -= amount;
        Ok(())
    }

    /// Adds a transaction to the wallet's history
    pub fn add_transaction(&mut self, transaction: Transaction) {
        self.transactions.push(transaction);
    }

    /// Gets the next nonce for transactions
    pub fn get_next_nonce(&mut self) -> u64 {
        self.nonce += 1;
        self.nonce
    }
}

/// Simple blockchain simulator
#[derive(Debug)]
pub struct Blockchain {
    pub wallets: HashMap<String, Wallet>,
    pub pending_transactions: Vec<Transaction>,
    pub confirmed_transactions: Vec<Transaction>,
}

impl Blockchain {
    /// Creates a new blockchain
    pub fn new() -> Self {
        Self {
            wallets: HashMap::new(),
            pending_transactions: Vec::new(),
            confirmed_transactions: Vec::new(),
        }
    }

    /// Creates a new wallet
    pub fn create_wallet(&mut self, address: String) -> Result<(), BlockchainError> {
        if self.wallets.contains_key(&address) {
            return Err(BlockchainError::ValidationError(
                "Wallet already exists".to_string(),
            ));
        }

        let wallet = Wallet::new(address.clone());
        self.wallets.insert(address, wallet);
        Ok(())
    }

    /// Gets a wallet by address
    pub fn get_wallet(&self, address: &str) -> Option<&Wallet> {
        self.wallets.get(address)
    }

    /// Gets a mutable wallet by address
    pub fn get_wallet_mut(&mut self, address: &str) -> Option<&mut Wallet> {
        self.wallets.get_mut(address)
    }

    /// Submits a transaction to the pending pool
    pub fn submit_transaction(&mut self, mut transaction: Transaction) -> Result<String, BlockchainError> {
        transaction.validate()?;

        // Check if sender exists and has sufficient balance
        let sender = self.get_wallet_mut(&transaction.from)
            .ok_or_else(|| BlockchainError::ValidationError("Sender wallet not found".to_string()))?;

        let total_cost = transaction.value + transaction.calculate_fee();
        if sender.balance < total_cost {
            return Err(BlockchainError::ValidationError(
                "Insufficient balance for transaction".to_string(),
            ));
        }

        // Generate transaction hash (simplified)
        transaction.hash = format!("0x{:x}", self.pending_transactions.len());
        
        self.pending_transactions.push(transaction.clone());
        Ok(transaction.hash)
    }

    /// Processes pending transactions (simplified mining)
    pub fn process_transactions(&mut self) -> Result<usize, BlockchainError> {
        let mut processed_count = 0;

        while let Some(transaction) = self.pending_transactions.pop() {
            // Subtract from sender
            if let Some(sender) = self.get_wallet_mut(&transaction.from) {
                let total_cost = transaction.value + transaction.calculate_fee();
                sender.subtract_balance(total_cost)?;
                sender.add_transaction(transaction.clone());
            }

            // Add to receiver
            if let Some(receiver) = self.get_wallet_mut(&transaction.to) {
                receiver.add_balance(transaction.value);
                receiver.add_transaction(transaction.clone());
            }

            self.confirmed_transactions.push(transaction);
            processed_count += 1;
        }

        Ok(processed_count)
    }

    /// Gets the total number of transactions
    pub fn get_transaction_count(&self) -> usize {
        self.confirmed_transactions.len()
    }

    /// Gets transaction by hash
    pub fn get_transaction(&self, hash: &str) -> Option<&Transaction> {
        self.confirmed_transactions.iter().find(|tx| tx.hash == hash)
    }
}

impl Default for Blockchain {
    fn default() -> Self {
        Self::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_transaction_creation() {
        let tx = Transaction::new(
            "0x123".to_string(),
            "0x456".to_string(),
            100,
            20,
            21000,
            1,
        );

        assert_eq!(tx.from, "0x123");
        assert_eq!(tx.to, "0x456");
        assert_eq!(tx.value, 100);
        assert_eq!(tx.calculate_fee(), 420000);
    }

    #[test]
    fn test_wallet_operations() {
        let mut wallet = Wallet::new("0x123".to_string());
        
        wallet.add_balance(1000);
        assert_eq!(wallet.balance, 1000);

        wallet.subtract_balance(500).unwrap();
        assert_eq!(wallet.balance, 500);

        let result = wallet.subtract_balance(600);
        assert!(result.is_err());
    }

    #[test]
    fn test_blockchain_operations() {
        let mut blockchain = Blockchain::new();
        
        // Create wallets
        blockchain.create_wallet("0x123".to_string()).unwrap();
        blockchain.create_wallet("0x456".to_string()).unwrap();

        // Add balance to sender
        blockchain.get_wallet_mut("0x123").unwrap().add_balance(1000);

        // Create and submit transaction
        let tx = Transaction::new(
            "0x123".to_string(),
            "0x456".to_string(),
            100,
            20,
            21000,
            1,
        );

        let tx_hash = blockchain.submit_transaction(tx).unwrap();
        assert!(!tx_hash.is_empty());

        // Process transactions
        let processed = blockchain.process_transactions().unwrap();
        assert_eq!(processed, 1);

        // Check balances
        assert_eq!(blockchain.get_wallet("0x123").unwrap().balance, 580); // 1000 - 100 - 420
        assert_eq!(blockchain.get_wallet("0x456").unwrap().balance, 100);
    }
}