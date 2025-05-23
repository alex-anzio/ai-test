"""
以太坊链交互Python代码示例
使用 web3.py 库与以太坊区块链进行交互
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
        初始化以太坊客户端

        Args:
            rpc_url: RPC节点URL
            private_key: 私钥（可选，用于发送交易）
        """
        self.w3 = Web3(Web3.HTTPProvider(rpc_url))

        # 如果连接的是POA网络（如BSC），需要添加中间件
        # self.w3.middleware_onion.inject(geth_poa_middleware, layer=0)

        self.private_key = private_key
        if private_key:
            self.account = self.w3.eth.account.from_key(private_key)
        else:
            self.account = None

        # 检查连接
        if not self.w3.is_connected():
            raise ConnectionError("无法连接到以太坊节点")

    def get_balance(self, address: str) -> Decimal:
        """获取地址的ETH余额"""
        balance_wei = self.w3.eth.get_balance(address)
        return Decimal(self.w3.from_wei(balance_wei, 'ether'))

    def get_block_info(self, block_number: str = 'latest') -> Dict[str, Any]:
        """获取区块信息"""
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
        """获取交易信息"""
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
        """发送ETH"""
        if not self.account:
            raise ValueError("需要私钥才能发送交易")

        # 获取nonce
        nonce = self.w3.eth.get_transaction_count(self.account.address)

        # 获取gas价格
        gas_price = self.w3.eth.gas_price

        # 构建交易
        transaction = {
            'to': to_address,
            'value': self.w3.to_wei(amount_eth, 'ether'),
            'gas': gas_limit,
            'gasPrice': gas_price,
            'nonce': nonce,
        }

        # 签名交易
        signed_txn = self.w3.eth.account.sign_transaction(transaction, self.private_key)

        # 发送交易
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.rawTransaction)

        return tx_hash.hex()

    def call_contract_function(self, contract_address: str, abi: list,
                             function_name: str, *args) -> Any:
        """调用智能合约只读函数"""
        contract = self.w3.eth.contract(address=contract_address, abi=abi)
        function = getattr(contract.functions, function_name)
        return function(*args).call()

    def send_contract_transaction(self, contract_address: str, abi: list,
                                function_name: str, *args, gas_limit: int = 200000) -> str:
        """发送智能合约交易"""
        if not self.account:
            raise ValueError("需要私钥才能发送交易")

        contract = self.w3.eth.contract(address=contract_address, abi=abi)
        function = getattr(contract.functions, function_name)

        # 获取nonce和gas价格
        nonce = self.w3.eth.get_transaction_count(self.account.address)
        gas_price = self.w3.eth.gas_price

        # 构建交易
        transaction = function(*args).build_transaction({
            'from': self.account.address,
            'gas': gas_limit,
            'gasPrice': gas_price,
            'nonce': nonce,
        })

        # 签名并发送交易
        signed_txn = self.w3.eth.account.sign_transaction(transaction, self.private_key)
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.rawTransaction)

        return tx_hash.hex()

    def wait_for_transaction(self, tx_hash: str, timeout: int = 120) -> Dict[str, Any]:
        """等待交易确认"""
        receipt = self.w3.eth.wait_for_transaction_receipt(tx_hash, timeout=timeout)
        return {
            'status': receipt['status'],
            'gas_used': receipt['gasUsed'],
            'block_number': receipt['blockNumber'],
            'transaction_hash': receipt['transactionHash'].hex()
        }

# ERC-20代币交互示例
class ERC20Token:
    def __init__(self, client: EthereumClient, token_address: str):
        self.client = client
        self.token_address = token_address

        # 标准ERC-20 ABI（简化版）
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
        """获取代币基本信息"""
        return {
            'name': self.client.call_contract_function(self.token_address, self.abi, 'name'),
            'symbol': self.client.call_contract_function(self.token_address, self.abi, 'symbol'),
            'decimals': self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        }

    def get_balance(self, address: str) -> Decimal:
        """获取代币余额"""
        decimals = self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        balance = self.client.call_contract_function(self.token_address, self.abi, 'balanceOf', address)
        return Decimal(balance) / Decimal(10 ** decimals)

    def transfer(self, to_address: str, amount: float) -> str:
        """转账代币"""
        decimals = self.client.call_contract_function(self.token_address, self.abi, 'decimals')
        amount_wei = int(amount * (10 ** decimals))

        return self.client.send_contract_transaction(
            self.token_address, self.abi, 'transfer', to_address, amount_wei
        )

# 使用示例
def main():
    # 配置
    RPC_URL = "https://mainnet.infura.io/v3/YOUR_PROJECT_ID"  # 替换为你的Infura项目ID
    PRIVATE_KEY = "YOUR_PRIVATE_KEY"  # 替换为你的私钥（注意安全）

    try:
        # 创建客户端
        client = EthereumClient(RPC_URL, PRIVATE_KEY)
        print(f"连接成功，当前区块高度: {client.w3.eth.block_number}")

        # 获取账户余额
        if client.account:
            balance = client.get_balance(client.account.address)
            print(f"账户地址: {client.account.address}")
            print(f"ETH余额: {balance}")

        # 获取最新区块信息
        block_info = client.get_block_info()
        print(f"最新区块信息: {block_info}")

        # ERC-20代币示例（USDC合约地址）
        usdc_address = "0xA0b86a33E6441E4c6C7e4B2A8A8E6C7C8D9E0F1A"  # 示例地址
        token = ERC20Token(client, usdc_address)

        # 获取代币信息
        token_info = token.get_token_info()
        print(f"代币信息: {token_info}")

        # 发送ETH示例（注释掉以避免意外发送）
        # tx_hash = client.send_eth("0x742d35Cc6634C0532925a3b8D6Ac6E7D1e2e0F1A", 0.001)
        # print(f"交易哈希: {tx_hash}")
        # receipt = client.wait_for_transaction(tx_hash)
        # print(f"交易确认: {receipt}")

    except Exception as e:
        print(f"错误: {e}")

if __name__ == "__main__":
    main()
