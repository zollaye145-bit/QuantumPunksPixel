require("dotenv").config();
require("@nomicfoundation/hardhat-ethers");
const accounts = process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [];
module.exports = {
  solidity: { version: "0.8.24", settings: { optimizer: { enabled: true, runs: 200 }, evmVersion: "paris" } },
  networks: {
    robinhood: { url: "https://rpc.mainnet.chain.robinhood.com", chainId: 4663, accounts },
    robinhoodTestnet: { url: "https://rpc.testnet.chain.robinhood.com", chainId: 46630, accounts }
  }
};
