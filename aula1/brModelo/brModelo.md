# Foi feito um modelo de funcionário em um banco de dados:

### Modelo conceitual:
![alt text](image-1.png)

### Modelo logico: 
![alt text](image.png)

### Modelo físico:

```CREATE TABLE Funcionario (
    CPF CHAR(14) PRIMARY KEY,
    Nome VARCHAR(100),
    Salario DECIMAL(10,2),
    Datanasc DATE,
    Rua VARCHAR(100),
    Numero INT,
    CEP CHAR(8),
    Complemento VARCHAR(254)
);
```

# Agora, Foi realizado um relacionamento entre funcionário e departamento:

### Modelo conceitual:
![alt text](image-2.png)

### Modelo lógico:
![alt text](image-4.png)

### Modelo físico:

```CREATE TABLE Funcionario (
    CPF CHAR(14) PRIMARY KEY,
    Nome VARCHAR(100),
    Salario DECIMAL(10,2),
    Datanasc DATE,
    Rua VARCHAR(100),
    Numero INT,
    CEP CHAR(8),
    Complemento VARCHAR(256)
);

CREATE TABLE Departameto (
    ID INT PRIMARY KEY,
    Nome VARCHAR(100),
    fk_Funcionario_CPF CHAR(14)
);
 
ALTER TABLE Departameto ADD CONSTRAINT FK_Departameto_2
    FOREIGN KEY (fk_Funcionario_CPF)
    REFERENCES Funcionario (CPF)
    ON DELETE CASCADE;
```


# Modelo COMPLETO:

![alt text](image-5.png)

