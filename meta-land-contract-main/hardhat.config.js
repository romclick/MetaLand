require('@openzeppelin/hardhat-upgrades');
require("@nomicfoundation/hardhat-toolbox");
require('hardhat-abi-exporter');
require("hardhat-contract-sizer");
require("solidity-coverage");

// 配置参考 .env.example里的，换成自己真实的，放到.env里就可以了
// config
const { config: dotenvConfig } = require("dotenv")
const { resolve } = require("path")
dotenvConfig({ path: resolve(__dirname, "./.env") })

const { ProxyAgent, setGlobalDispatcher } = require("undici");
const proxyAgent = new ProxyAgent("http://127.0.0.1:7890");
setGlobalDispatcher(proxyAgent);

const SEPOLIA_PK_ONE = process.env.SEPOLIA_PK_ONE
const SEPOLIA_PK_TWO = process.env.SEPOLIA_PK_TWO
const SEPOLIA_PK_THREE = process.env.SEPOLIA_PK_THREE
if (!SEPOLIA_PK_ONE) {
  throw new Error("Please set at least one private key in a .env file")
}
if (!SEPOLIA_PK_TWO) {
  throw new Error("Please set two private key in a .env file, in case of interact.js not working...")
}
if (!SEPOLIA_PK_THREE) {
  throw new Error("Please set three private key in a .env file, in case of interact.js not working...")
}

const MAINNET_PK = process.env.MAINNET_PK
const MAINNET_ALCHEMY_AK = process.env.MAINNET_ALCHEMY_AK

const SEPOLIA_ALCHEMY_AK = process.env.SEPOLIA_ALCHEMY_AK
if (!SEPOLIA_ALCHEMY_AK) {
  throw new Error("Please set your SEPOLIA_ALCHEMY_AK in a .env file")
}

task("extract-abi", "Extracts ABI from compiled contracts")
  .addParam("contract", "The name of the contract")
  .setAction(async (taskArgs) => {
    const fs = require("fs");
    const contractName = taskArgs.contract;
    const artifact = await artifacts.readArtifact(contractName);

    fs.writeFileSync(
      `${contractName}.json`,
      JSON.stringify(artifact.abi, null, 2)
    );

    console.log(`ABI for ${contractName} written to ${contractName}.json`);
  });

module.exports = {
  solidity: {
    version: "0.8.20",

    settings: {
      evmVersion: "shanghai",
      optimizer: {
        enabled: true,
        runs: 200, // 增加 runs 值以提高优化效果
      },
    },
  },
  networks: {
    mainnet: {
      url: `https://eth-mainnet.g.alchemy.com/v2/${MAINNET_ALCHEMY_AK}`,
      accounts: [`${MAINNET_PK}`],
      saveDeployments: true,
      chainId: 1,
    },
    sepolia: {
      url: `https://eth-sepolia.g.alchemy.com/v2/${SEPOLIA_ALCHEMY_AK}`,
      accounts: [`${SEPOLIA_PK_ONE}`, `${SEPOLIA_PK_TWO}`, `${SEPOLIA_PK_THREE}`],
      timeout: 120000, // 120秒
    },
  },
  abiExporter: {
    path: './abi',  // 导出路径
    clear: true,    // 每次编译前清空目录
    flat: true,     // 扁平化输出（不创建子目录）
  },
  etherscan: {
    apiKey: process.env.ETHER_SCAN_API_KEY,
    timeout: 60000,
  },
  sourcify: {
    enabled: true,
    // Optional: specify a different Sourcify server
    apiUrl: "https://sourcify.dev/server",
    // Optional: specify a different Sourcify repository
    browserUrl: "https://repo.sourcify.dev",
  },
  contractSizer: {
    alphaSort: true,
    runOnCompile: false, // 编译时自动显示大小
    disambiguatePaths: false,
  },
  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts"
  },
};
