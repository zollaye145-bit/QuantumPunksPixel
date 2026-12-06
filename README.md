# QuantumPunksPixel

10,000 punks on Robinhood Chain. Dynamic price, 5% fee, wallet created in the browser.

- `index.html`: the mint site (static, no build step)
- `contracts/Punks.sol`: the contract
- `scripts/deploy.js`: deploy script

## Deploy
```
npm install
copy .env.example .env     # then edit .env (never commit it)
npx hardhat compile
npx hardhat run scripts/deploy.js --network robinhoodTestnet
```
Then put the contract address in `CFG.contract` inside `index.html`.
