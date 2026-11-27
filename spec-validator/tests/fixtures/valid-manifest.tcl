spec-manifest 1.0

yang {
  testmod  fixtures/valid.yang
}

cpn {
  testnet  fixtures/valid.cpn
}

likec4 {
  testdiag  fixtures/valid.likec4
}

gherkin {
  testfeature  fixtures/valid.feature
}

implementation {
  {fixtures/orphan.py} {
    yang  {testmod}
    cpn   {testnet}
  }
}
