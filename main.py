"""
Ethereum blockchain interaction Python code example
Using web3.py library to interact with Ethereum blockchain
"""

from web3 import Web3
from web3.middleware import geth_poa_middleware
import json
import os
from typing import Optional, Dict, Any
from decimal import Decimal

class EthereumClient:
    def __init__(self, rpc_url: str, private_key: Optional[str] = None):
        """
        Initialize Ethereum client

        Args:
            rpc_url: RPC node URL
            private_key: Private key (optional, used for sending transactions)
        """
        self.w3 = Web3(Web3.HTTPProvider(rpc_url))

        # If connecting to POA network (like BSC), need to add middleware
        # self.w3.middleware_onion.inject(geth_poa_middleware, layer=0)

        self.private_key = private_key
        if private_key:
            self.account = self.w3.eth.account.from_key(private_key)
        else:
            self.account = None

        # Check connection
        if not self.w3.is_connected():
            raise ConnectionError("Unable to connect to Ethereum node")

    def get_balance(self, address: str) -> Decimal:
        """Get ETH balance of address"""
        balance_wei = self.w3.eth.get_balance(address)
        return Decimal(self.w3.from_wei(balance_wei, 'ether'))

    def get_block_info(self, block_number: str = 'latest') -> Dict[str, Any]:
        """Get block information"""
        block = self.w3.eth.get_block(block_number)
        return {
            'number': block['number'],
            'hash': block['hash'].hex(),
            'timestamp': block['timestamp'],
            'gas_used': block['gasUsed'],
            'gas_limit': block['gasLimit'],
            'transaction_count': len(block['transactions'])
        }

    def get_transaction(self, tx_hash: str) -> Dict[str, Any]:
        """Get transaction information"""
        tx = self.w3.eth.get_transaction(tx_hash)
        receipt = self.w3.eth.get_transaction_receipt(tx_hash)

        return {
            'hash': tx['hash'].hex(),
            'from': tx['from'],
            'to': tx['to'],
            'value': self.w3.from_wei(tx['value'], 'ether'),
            'gas': tx['gas'],
            'gas_price': self.w3.from_wei(tx['gasPrice'], 'gwei'),
            'status': receipt['status'],
            'gas_used': receipt['gasUsed'],
            'block_number': receipt['blockNumber']
        }

    def send_eth(self, to_address: str, amount_eth: float, gas_limit: int = 21000) -> str:
        """Send ETH"""
        if not self.account:
            raise ValueError("Private key required to send transactions")

        # Get nonce
        nonce = self.w3.eth.get_transaction_count(self.account.address)

        # Get gas price
        gas_price = self.w3.eth.gas_price

        # Build transaction
        transaction = {
            'to': to_address,
            'value': self.w3.to_wei(amount_eth, 'ether'),
            'gas': gas_limit,
            'gasPrice': gas_price,
            'nonce': nonce,
        }

        # Sign transaction
        signed_txn = self.w3.eth.account.sign_transaction(transaction, self.private_key)

        # Send transaction
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.rawTransaction)

        return tx_hash.hex()

    def call_contract_function(self, contract_address: str, abi: list,
                             function_name: str, *args) -> Any:
        """Call smart contract read-only function"""
        contract = self.w3.eth.contract(address=contract_address, abi=abi)
        function = getattr(contract.functions, function_name)
        return function(*args).call()

    def send_contract_transaction(self, contract_address: str, abi: list,
                                function_name: str, *args, gas_limit: int = 200000) -> str:
        """Send smart contract transaction"""
        if not self.account:
            raise ValueError("Private key required to send transactions")

        contract = self.w3.eth.contract(address=contract_address, abi=abi)
        function = getattr(contract.functions, function_name)

        # Get nonce and gas price
        nonce = self.w3.eth.get_transaction_count(self.account.address)
        gas_price = self.w3.eth.gas_price

        # Build transaction
        transaction = function(*args).build_transaction({
            'from': self.account.address,
            'gas': gas_limit,
            'gasPrice': gas_price,
            'nonce': nonce,
        })

        # Sign and send transaction
        signed_txn = self.w3.eth.account.sign_transaction(transaction, self.private_key)
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.rawTransaction)

        return tx_hash.hex()

    def wait_for_transaction(self, tx_hash: str, timeout: int = 120) -> Dict[str, Any]:
        """Wait for transaction confirmation"""
        receipt = self.w3.eth.wait_for_transaction_receipt(tx_hash, timeout=timeout)
        return {
            'status': receipt['status'],
            'gas_used': receipt['gasUsed'],
            'block_number': receipt['blockNumber'],
            'transaction_hash': receipt['transactionHash'].hex()
        }

# ERC-20 token interaction example
class ERC20Token:
    def __init__(self, client: EthereumClient, token_address: str):
        self.client = client
        self.token_address = token_address

        # Standard ERC-20 ABI (simplified version)
        self.abi = [
            {
                "constant": True,
                "inputs": [],
                "name": "name",
                "outputs": [{"name": "", "type": "string"}],
                "type": "function"
            },
            {
                "constant": True,
                "inputs": [],
                "name": "symbol",
                "outputs": [{"name": "", "type": "string"}],
                "type": "function"
            },
            {
                "constant": True,
                "inputs": [],
                "name": "decimals",
                "outputs": [{"name": "", "type": "uint8"}],
                "type": "function"
            },
            {
                "constant": True,
                "inputs": [{"name": "_owner", "type": "address"}],
                "name": "balanceOf",
                "outputs": [{"name": "balance", "type": "uint256"}],
                "type": "function"
            },
            {
                "constant": False,
                "inputs": [
                    {"name": "_to", "type": "address"},
                    {"name": "_value", "type": "uint256"}
                ],
                "name": "transfer",
                "outputs": [{"name": "", "type": "bool"}],
                "type": "function"
            },
            {
                "constant": True,
                "inputs": [
                    {"name": "_owner", "type": "address"},
                    {"name": "_spender", "type": "address"}
                ],
                "name": "allowance",
                "outputs": [{"name": "", "type": "uint256"}],
                "type": "function"
            },
            {
                "constant": False,
                "inputs": [
                    {"name": "_spender", "type": "address"},
                    {"name": "_value", "type": "uint256"}
                ],
                "name": "approve",
                "outputs": [{"name": "", "type": "bool"}],
                "type": "function"
            }
        ]

    def get_token_info(self) -> Dict[str, Any]:
        """Get token basic information"""
        return {
            'name': self.client.call_contract_function(self.token_address, self.abi, 'name'),
            'symbol': self.client.call_contract_function(self.token_address, self.abi, 'symbol'),
            'decimals': self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        }

    def get_balance(self, address: str) -> Decimal:
        """Get token balance"""
        decimals = self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        balance = self.client.call_contract_function(self.token_address, self.abi, 'balanceOf', address)
        return Decimal(balance) / Decimal(10 ** decimals)

    def transfer(self, to_address: str, amount: float) -> str:
        """Transfer tokens"""
        decimals = self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        amount_wei = int(amount * (10 ** decimals))

        return self.client.send_contract_transaction(
            self.token_address, self.abi, 'transfer', to_address, amount_wei
        )

# Usage example
def main():
    # Configuration
    RPC_URL = "https://mainnet.infura.io/v3/YOUR_PROJECT_ID"  # Replace with your Infura project ID
    PRIVATE_KEY = "YOUR_PRIVATE_KEY"  # Replace with your private key (security note)

    try:
        # Create client
        client = EthereumClient(RPC_URL, PRIVATE_KEY)
        print(f"Connection successful, current block height: {client.w3.eth.block_number}")

        # Get account balance
        if client.account:
            balance = client.get_balance(client.account.address)
            print(f"Account address: {client.account.address}")
            print(f"ETH balance: {balance}")

        # Get latest block information
        block_info = client.get_block_info()
        print(f"Latest block info: {block_info}")

        # ERC-20 token example (USDC contract address)
        usdc_address = "0xA0b86a33E6441E4c6C7e4B2A8A8E6C7C8D9E0F1A"  # Example address
        token = ERC20Token(client, usdc_address)

        # Get token information
        token_info = token.get_token_info()
        print(f"Token info: {token_info}")

        # Send ETH example (commented out to avoid accidental sending)
        # tx_hash = client.send_eth("0x742d35Cc6634C0532925a3b8D6Ac6E7D1e2e0F1A", 0.001)
        # print(f"Transaction hash: {tx_hash}")
        # receipt = client.wait_for_transaction(tx_hash)
        # print(f"Transaction confirmation: {receipt}")

    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    main()
