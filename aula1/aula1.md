# Implementacao De Banco De Dados
# Eduardo Butzen - Ciência da Computação - 4 semestre - 31/07/2026


### Boa práticas

- Regras gerais (Aplicavel a todos os objetos):
     
    - Snake case (__user_info__)  
    - Pascal case (__userInfo__)
    - Evite Palavras-Chave Reservadas: Nunca nomeie um objeto com uma palavra reservada do SQL, como SELECT, TABLE, CREATE, INDEX, etc.
    - Idioma: Mantenha um único idioma para todos os objetos do banco de dados, preferencialmente o português ou o inglês, dependendo do contexto da equipe e do projeto  
    - Toda entidade em relacionamento deve conter uma chave primária. 

### Modelo de entidade e relacionamento conceitual:

![alt text](image.png)
  

 ### por que usar SGBD?
 - Para eliminar duplicidade.
 - Para relacionar os dados corretamente.
 - Por conta de um volume grande de dados, é necessário tercerizar o serviço.


 ### Conceitos:

- Atributo composto (contém mais de um item)
    - Exemplo: Endereço
- Atributo Multivalorado(Um usuário pode conter um ou mais desse atributo)
    - Exemplo: Telefone     
- Atributo monovalorado (Possui apenas um valor para cada registro)
    - Exemplo: data de nascimento de um aluno.

- Cardinalidade Min-Max:
    - Define os limites mínimo e máximo de vezes que uma entidade pode se ligar a outra em um banco de dados.     

- Sempre que o relacionamento for N..N, o relacionamento cria uma __entidade__.
