package main

import (
	"context"
	"crypto/ecdsa"
	"fmt"
	"log"
	"math/big"
	"os"

	"github.com/ethereum/go-ethereum/accounts/abi/bind"
	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/crypto"
	"github.com/ethereum/go-ethereum/ethclient"
)

// BlockchainClient represents an Ethereum blockchain client
type BlockchainClient struct {
	client     *ethclient.Client
	privateKey *ecdsa.PrivateKey
	address    common.Address
	chainID    *big.Int
}

// NewBlockchainClient creates a new blockchain client
func NewBlockchainClient(rpcURL, privateKeyHex string) (*BlockchainClient, error) {
	client, err := ethclient.Dial(rpcURL)
	if err != nil {
		return nil, fmt.Errorf("failed to connect to Ethereum client: %w", err)
	}

	privateKey, err := crypto.HexToECDSA(privateKeyHex)
	if err != nil {
		return nil, fmt.Errorf("invalid private key: %w", err)
	}

	publicKey := privateKey.Public()
	publicKeyECDSA, ok := publicKey.(*ecdsa.PublicKey)
	if !ok {
		return nil, fmt.Errorf("error casting public key to ECDSA")
	}

	address := crypto.PubkeyToAddress(*publicKeyECDSA)

	chainID, err := client.NetworkID(context.Background())
	if err != nil {
		return nil, fmt.Errorf("failed to get network ID: %w", err)
	}

	return &BlockchainClient{
		client:     client,
		privateKey: privateKey,
		address:    address,
		chainID:    chainID,
	}, nil
}

// GetBalance returns the ETH balance of the client's address
func (bc *BlockchainClient) GetBalance(ctx context.Context) (*big.Int, error) {
	balance, err := bc.client.BalanceAt(ctx, bc.address, nil)
	if err != nil {
		return nil, fmt.Errorf("failed to get balance: %w", err)
	}
	return balance, nil
}

// GetBlockNumber returns the latest block number
func (bc *BlockchainClient) GetBlockNumber(ctx context.Context) (uint64, error) {
	blockNumber, err := bc.client.BlockNumber(ctx)
	if err != nil {
		return 0, fmt.Errorf("failed to get block number: %w", err)
	}
	return blockNumber, nil
}

// CreateTransactor creates a new transactor for contract interactions
func (bc *BlockchainClient) CreateTransactor(ctx context.Context) (*bind.TransactOpts, error) {
	gasPrice, err := bc.client.SuggestGasPrice(ctx)
	if err != nil {
		return nil, fmt.Errorf("failed to suggest gas price: %w", err)
	}

	auth, err := bind.NewKeyedTransactorWithChainID(bc.privateKey, bc.chainID)
	if err != nil {
		return nil, fmt.Errorf("failed to create transactor: %w", err)
	}

	auth.Value = big.NewInt(0)     // in wei
	auth.GasLimit = uint64(300000) // in units
	auth.GasPrice = gasPrice

	return auth, nil
}

// GetTransactionReceipt gets the receipt for a transaction
func (bc *BlockchainClient) GetTransactionReceipt(ctx context.Context, txHash common.Hash) error {
	receipt, err := bc.client.TransactionReceipt(ctx, txHash)
	if err != nil {
		return fmt.Errorf("failed to get transaction receipt: %w", err)
	}

	if receipt.Status == 1 {
		fmt.Printf("Transaction successful: %s\n", txHash.Hex())
	} else {
		fmt.Printf("Transaction failed: %s\n", txHash.Hex())
	}

	fmt.Printf("Gas used: %d\n", receipt.GasUsed)
	fmt.Printf("Block number: %d\n", receipt.BlockNumber.Uint64())

	return nil
}

// Close closes the blockchain client connection
func (bc *BlockchainClient) Close() {
	bc.client.Close()
}

// WalletInfo represents wallet information
type WalletInfo struct {
	Address     string   `json:"address"`
	Balance     *big.Int `json:"balance"`
	BlockNumber uint64   `json:"block_number"`
}

// GetWalletInfo returns comprehensive wallet information
func (bc *BlockchainClient) GetWalletInfo(ctx context.Context) (*WalletInfo, error) {
	balance, err := bc.GetBalance(ctx)
	if err != nil {
		return nil, err
	}

	blockNumber, err := bc.GetBlockNumber(ctx)
	if err != nil {
		return nil, err
	}

	return &WalletInfo{
		Address:     bc.address.Hex(),
		Balance:     balance,
		BlockNumber: blockNumber,
	}, nil
}

func main() {
	rpcURL := os.Getenv("ETH_RPC_URL")
	if rpcURL == "" {
		rpcURL = "https://mainnet.infura.io/v3/YOUR_PROJECT_ID"
	}

	privateKeyHex := os.Getenv("PRIVATE_KEY")
	if privateKeyHex == "" {
		log.Fatal("PRIVATE_KEY environment variable is required")
	}

	// Remove '0x' prefix if present
	if len(privateKeyHex) > 2 && privateKeyHex[:2] == "0x" {
		privateKeyHex = privateKeyHex[2:]
	}

	client, err := NewBlockchainClient(rpcURL, privateKeyHex)
	if err != nil {
		log.Fatalf("Failed to create blockchain client: %v", err)
	}
	defer client.Close()

	ctx := context.Background()

	// Get wallet information
	walletInfo, err := client.GetWalletInfo(ctx)
	if err != nil {
		log.Fatalf("Failed to get wallet info: %v", err)
	}

	fmt.Printf("Wallet Address: %s\n", walletInfo.Address)
	fmt.Printf("Balance: %s wei\n", walletInfo.Balance.String())
	fmt.Printf("Latest Block: %d\n", walletInfo.BlockNumber)

	// Convert balance to ETH
	balanceETH := new(big.Float)
	balanceETH.SetString(walletInfo.Balance.String())
	ethValue := new(big.Float).Quo(balanceETH, big.NewFloat(1e18))
	fmt.Printf("Balance: %s ETH\n", ethValue.String())
}
