# NFT Marketplace

Smart contract de un marketplace de NFTs (ERC-721) con ventas a precio fijo en ETH, desarrollado con [Foundry](https://book.getfoundry.sh/) y [OpenZeppelin](https://www.openzeppelin.com/contracts). Proyecto de aprendizaje del programa BlockChain Accelerator.

Un vendedor publica un NFT que posee indicando su precio. Cualquier comprador puede adquirirlo pagando ese precio: el contrato transfiere el NFT al comprador y el ETH al vendedor en una sola transacción. El contrato no custodia los NFTs: permanecen en la wallet del vendedor hasta que se concreta la venta.

## Cómo funciona

```
Vendedor                    NFTMarketplace                    Comprador
   │  approve(marketplace, id)    │                               │
   │─────────────────────────────▶│ (en el contrato ERC-721)      │
   │  listNFT(nft, id, precio)    │                               │
   │─────────────────────────────▶│ guarda el listing             │
   │                              │        buyNFT(nft, id) + ETH  │
   │                              │◀──────────────────────────────│
   │◀── ETH (precio) ─────────────│── NFT (safeTransferFrom) ────▶│
```

### Funciones

| Función | Descripción |
|---|---|
| `listNFT(nftAddress, tokenId, price)` | Publica un NFT a la venta. Solo el dueño actual puede listarlo y el precio debe ser mayor que cero. |
| `buyNFT(nftAddress, tokenId)` | Compra un NFT listado enviando ETH (`msg.value >= price`). Elimina el listing, transfiere el NFT al comprador y paga al vendedor. |
| `cancelListing(nftAddress, tokenId)` | Cancela un listing. Solo puede hacerlo el vendedor que lo creó. |
| `listings(nftAddress, tokenId)` | Consulta pública de un listing (`seller`, `nftAddress`, `tokenId`, `price`). |

### Eventos

`NFTListed`, `NFTCancelled` y `NFTSold`, con `seller`/`buyer`, `nftAddress` y `tokenId` indexados.

### Seguridad

- `ReentrancyGuard` (`nonReentrant`) en todas las funciones que modifican estado.
- Patrón *checks-effects-interactions* en `buyNFT`: el listing se elimina antes de transferir el NFT y el pago.
- Se usa `safeTransferFrom` y se verifica que el pago al vendedor sea exitoso.

## Estructura

```
src/NFTMarketplace.sol        Contrato principal
test/NFTMarketplace.t.sol     Tests (incluye un ERC-721 mock)
lib/                          Dependencias como submódulos: forge-std y openzeppelin-contracts
.github/workflows/test.yml    CI: forge fmt, build y test
```

## Requisitos

- [Foundry](https://book.getfoundry.sh/getting-started/installation) (`forge`, `cast`, `anvil`)
- Git

## Uso

```shell
# Clonar incluyendo las dependencias (submódulos)
git clone --recurse-submodules https://github.com/FabianArancibiaM/nft-marketplace.git
cd nft-marketplace

# Compilar
forge build

# Ejecutar tests
forge test -vvv

# Formato y reporte de gas
forge fmt
forge test --gas-report
```

Si clonaste sin `--recurse-submodules`: `git submodule update --init --recursive`.

### Tests

Los tests cubren los casos principales:

- Listar con precio cero o sin ser dueño (revert).
- Listar correctamente y cancelar (por el vendedor y por un tercero, que revierte).
- Comprar un NFT no listado o con fondos insuficientes (revert).
- Compra exitosa: el listing se elimina, el NFT cambia de dueño y el vendedor recibe el ETH.

### Despliegue

Nunca subas claves privadas al repositorio. Usa variables de entorno (`.env` ya está en `.gitignore`) o un keystore de Foundry:

```shell
forge create src/NFTMarketplace.sol:NFTMarketplace \
  --rpc-url <RPC_URL> \
  --account <NOMBRE_DEL_KEYSTORE>
```

## Limitaciones conocidas

Es un proyecto educativo, no está auditado ni pensado para producción. Aspectos a mejorar:

- **Excedente de ETH:** si el comprador envía más que el precio, la diferencia queda en el contrato (no se devuelve).
- **Listings obsoletos:** si el vendedor transfiere el NFT o revoca la aprobación, el listing sigue existiendo y `buyNFT` revertirá.
- **Aprobación:** el vendedor debe aprobar el marketplace en el contrato ERC-721 antes de la compra; `listNFT` no lo verifica.
- Sin comisiones, regalías (ERC-2981) ni soporte para ERC-1155.
- `Ownable` está incluido pero aún sin funciones de administración.

## Stack

Solidity `^0.8.24` · Foundry · OpenZeppelin Contracts v5.7.0 · forge-std v1.17.0

## Licencia

Unlicense (según el encabezado SPDX del contrato).
