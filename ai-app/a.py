from langchain.llms import OpenAI
from langchain.prompts import ChatMessagePromptTemplate

x = ChatMessagePromptTemplate.from_template("Hello, world!")
y = ChatMessagePromptTemplate.from_template("You are a helpful assistant.")

llm = OpenAI(model="gpt-3.5-turbo")

chain = x | y | llm

print(chain.invoke("Hello, world!"))
