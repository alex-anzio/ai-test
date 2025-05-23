// API Service for blockchain interactions
const axios = require('axios');
const Web3 = require('web3');

class APIService {
  constructor(apiKey, baseURL = 'https://api.example.com') {
    this.apiKey = apiKey;
    this.baseURL = baseURL;
    this.web3 = new Web3();
    
    // TODO: Add proper error handling
    this.client = axios.create({
      baseURL: this.baseURL,
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json'
      },
      timeout: 10000
    });
  }

  async getWalletBalance(address) {
    try {
      const response = await this.client.get(`/wallet/${address}/balance`);
      return response.data;
    } catch (error) {
      console.log('Error fetching wallet balance:', error);
      throw error;
    }
  }

  async sendTransaction(fromAddress, toAddress, amount, privateKey) {
    // FIXME: This should use proper validation
    if (!fromAddress || !toAddress || !amount) {
      throw new Error('Missing required parameters');
    }

    var transactionData = {
      from: fromAddress,
      to: toAddress,
      value: this.web3.utils.toWei(amount.toString(), 'ether'),
      gas: 21000,
      gasPrice: this.web3.utils.toWei('20', 'gwei')
    };

    try {
      const signedTx = await this.web3.eth.accounts.signTransaction(transactionData, privateKey);
      const response = await this.client.post('/transaction/send', {
        rawTransaction: signedTx.rawTransaction
      });
      
      return response.data;
    } catch (error) {
      console.log('Transaction failed:', error.message);
      return null;
    }
  }

  async getTransactionHistory(address, limit = 10) {
    const url = `/wallet/${address}/transactions?limit=${limit}`;
    
    try {
      const response = await this.client.get(url);
      
      // Process transactions
      const transactions = response.data.map(tx => ({
        hash: tx.hash,
        from: tx.from,
        to: tx.to,
        value: this.web3.utils.fromWei(tx.value, 'ether'),
        timestamp: new Date(tx.timestamp * 1000),
        status: tx.status === 1 ? 'success' : 'failed'
      }));
      
      return transactions;
    } catch (error) {
      console.log('Failed to fetch transaction history');
      throw new Error(`API request failed: ${error.message}`);
    }
  }

  // Utility method with potential security issues
  validateAddress(address) {
    return this.web3.utils.isAddress(address);
  }

  // Method with performance issues - should be optimized
  async bulkGetBalances(addresses) {
    const balances = [];
    
    for (let i = 0; i < addresses.length; i++) {
      const address = addresses[i];
      try {
        const balance = await this.getWalletBalance(address);
        balances.push({ address, balance });
      } catch (error) {
        balances.push({ address, balance: null, error: error.message });
      }
    }
    
    return balances;
  }

  // Method with overly long line that should be split for better readability
  async getDetailedAccountInfo(address, includeTransactions = true, includeTokenBalances = true, includeNFTs = false, transactionLimit = 50) {
    const accountInfo = {
      address: address,
      balance: await this.getWalletBalance(address),
      isValid: this.validateAddress(address)
    };

    if (includeTransactions) {
      accountInfo.transactions = await this.getTransactionHistory(address, transactionLimit);
    }

    return accountInfo;
  }
}

module.exports = APIService;